@tool
extends EditorPlugin

## 场景快照对比器 - Scene Snapshot Comparer
## 保存场景快照，对比不同版本差异，可视化显示节点变更历史

const SNAPSHOTS_DIR := "user://scene_snapshots/"

var _editor_interface: EditorInterface
var _bottom_panel: Control
var _snapshots: Array[Dictionary] = []


func _enter_tree() -> void:
	_editor_interface = get_editor_interface()
	DirAccess.make_dir_recursive_absolute(SNAPSHOTS_DIR)
	_load_snapshots()
	_create_bottom_panel()
	add_tool_menu_item("快照: 保存当前场景", _save_snapshot)
	add_tool_menu_item("快照: 对比两个版本", _compare_snapshots)
	print("[SceneSnapshot] 插件已加载")


func _exit_tree() -> void:
	if _bottom_panel:
		remove_control_from_bottom_panel(_bottom_panel)
		_bottom_panel.queue_free()
	remove_tool_menu_item("快照: 保存当前场景")
	remove_tool_menu_item("快照: 对比两个版本")


func _create_bottom_panel() -> void:
	_bottom_panel = VBoxContainer.new()
	_bottom_panel.custom_minimum_size.y = 300
	
	var header := Label.new()
	header.text = "📸 场景快照对比器"
	header.add_theme_font_size_override("font_size", 18)
	_bottom_panel.add_child(header)
	
	var btn_bar := HBoxContainer.new()
	var save_btn := Button.new()
	save_btn.text = "💾 保存快照"
	save_btn.pressed.connect(_save_snapshot)
	btn_bar.add_child(save_btn)
	
	var compare_btn := Button.new()
	compare_btn.text = "🔍 对比选中"
	compare_btn.pressed.connect(_compare_snapshots)
	btn_bar.add_child(compare_btn)
	
	var delete_btn := Button.new()
	delete_btn.text = "🗑️ 删除选中"
	delete_btn.pressed.connect(_delete_selected)
	btn_bar.add_child(delete_btn)
	
	_bottom_panel.add_child(btn_bar)
	
	var list := ItemList.new()
	list.name = "SnapshotList"
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.select_mode = ItemList.SELECT_MULTI
	_bottom_panel.add_child(list)
	
	var output := TextEdit.new()
	output.name = "OutputArea"
	output.editable = false
	output.custom_minimum_size.y = 150
	_bottom_panel.add_child(output)
	
	var status := Label.new()
	status.name = "StatusLabel"
	status.text = "共 %d 个快照" % _snapshots.size()
	_bottom_panel.add_child(status)
	
	_refresh_list()
	add_control_to_bottom_panel(_bottom_panel, "场景快照")


func _save_snapshot() -> void:
	var scene := _editor_interface.get_current_scene()
	if not scene:
		_update_status("没有打开的场景")
		return
	
	var snapshot := {
		"timestamp": Time.get_datetime_string_from_system(),
		"scene_path": scene.scene_file_path,
		"nodes": _serialize_tree(scene),
	}
	
	_snapshots.append(snapshot)
	
	# 保存到文件
	var file_name := "snapshot_%s.json" % Time.get_unix_time_from_system()
	var path := SNAPSHOTS_DIR + file_name
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(snapshot, "\t"))
	
	_refresh_list()
	_update_status("快照已保存: %s" % snapshot["timestamp"])


func _serialize_tree(node: Node) -> Array:
	var result: Array = []
	_serialize_recursive(node, result, "")
	return result


func _serialize_recursive(node: Node, result: Array, parent_path: String) -> void:
	var node_path := parent_path + "/" + node.name if parent_path != "" else node.name
	
	var props: Dictionary = {
		"path": node_path,
		"type": node.get_class(),
	}
	
	if node is Node2D:
		props["position"] = {"x": (node as Node2D).position.x, "y": (node as Node2D).position.y}
	if node is Control:
		props["position"] = {"x": (node as Control).position.x, "y": (node as Control).position.y}
		props["size"] = {"x": (node as Control).size.x, "y": (node as Control).size.y}
	
	result.append(props)
	for child in node.get_children():
		_serialize_recursive(child, result, node_path)


func _load_snapshots() -> void:
	_snapshots.clear()
	var dir := DirAccess.open(SNAPSHOTS_DIR)
	if not dir:
		return
	
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if file_name.ends_with(".json"):
			var json := JSON.new()
			var content := FileAccess.get_file_as_string(SNAPSHOTS_DIR + file_name)
			if json.parse(content) == OK:
				_snapshots.append(json.data)
		file_name = dir.get_next()


func _compare_snapshots() -> void:
	if _bottom_panel:
		var list := _bottom_panel.get_node_or_null("SnapshotList") as ItemList
		if list and list.get_selected_items().size() >= 2:
			var idx_a := list.get_selected_items()[0]
			var idx_b := list.get_selected_items()[1]
			_compare_two(idx_a, idx_b)
		else:
			_update_status("请选择2个快照进行对比")


func _compare_two(idx_a: int, idx_b: int) -> void:
	var a: Dictionary = _snapshots[idx_a]
	var b: Dictionary = _snapshots[idx_b]
	
	var nodes_a: Dictionary = {}
	for node in a["nodes"]:
		nodes_a[node["path"]] = node
	
	var nodes_b: Dictionary = {}
	for node in b["nodes"]:
		nodes_b[node["path"]] = node
	
	var added: Array = []
	var removed: Array = []
	var modified: Array = []
	
	# 检查新增和修改
	for path in nodes_b:
		if not nodes_a.has(path):
			added.append(path)
		else:
			if nodes_a[path] != nodes_b[path]:
				modified.append(path)
	
	# 检查删除
	for path in nodes_a:
		if not nodes_b.has(path):
			removed.append(path)
	
	var report := "# 场景快照对比\n\n"
	report += "A: %s\n" % a["timestamp"]
	report += "B: %s\n\n" % b["timestamp"]
	report += "## 新增节点 (%d)\n\n" % added.size()
	for p in added:
		report += "- `+` %s (%s)\n" % [p, nodes_b[p]["type"]]
	report += "\n## 删除节点 (%d)\n\n" % removed.size()
	for p in removed:
		report += "- `-` %s (%s)\n" % [p, nodes_a[p]["type"]]
	report += "\n## 修改节点 (%d)\n\n" % modified.size()
	for p in modified:
		report += "- `~` %s (%s)\n" % [p, nodes_b[p]["type"]]
	
	if _bottom_panel:
		(_bottom_panel.get_node_or_null("OutputArea") as TextEdit).text = report
	
	_update_status("对比完成: +(%d) -( %d) ~(%d)" % [added.size(), removed.size(), modified.size()])


func _delete_selected() -> void:
	if not _bottom_panel:
		return
	var list := _bottom_panel.get_node_or_null("SnapshotList") as ItemList
	if not list:
		return
	
	var indices := list.get_selected_items()
	indices.sort()
	indices.reverse()
	
	for idx in indices:
		_snapshots.remove_at(idx)
	
	_refresh_list()
	_update_status("已删除 %d 个快照" % indices.size())


func _refresh_list() -> void:
	if not _bottom_panel:
		return
	var list := _bottom_panel.get_node_or_null("SnapshotList") as ItemList
	if not list:
		return
	
	list.clear()
	for snap in _snapshots:
		var text := "%s | %s" % [snap.get("timestamp", "?"), snap.get("scene_path", "?")]
		list.add_item(text)


func _update_status(text: String) -> void:
	if _bottom_panel and _bottom_panel.has_node("StatusLabel"):
		_bottom_panel.get_node("StatusLabel").text = text