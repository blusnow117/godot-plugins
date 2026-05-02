@tool
extends EditorPlugin

## 信号地图生成器 - Signal Map Generator
## 分析项目中信号连接关系，生成可视化文档和Mermaid流程图

var _editor_interface: EditorInterface
var _bottom_panel: Control


func _enter_tree() -> void:
	_editor_interface = get_editor_interface()
	_create_bottom_panel()
	add_tool_menu_item("信号地图: 分析当前场景", _analyze_current_scene)
	add_tool_menu_item("信号地图: 分析全部场景", _analyze_all_scenes)
	print("[SignalMap] 插件已加载")


func _exit_tree() -> void:
	if _bottom_panel:
		remove_control_from_bottom_panel(_bottom_panel)
		_bottom_panel.queue_free()
	remove_tool_menu_item("信号地图: 分析当前场景")
	remove_tool_menu_item("信号地图: 分析全部场景")


func _create_bottom_panel() -> void:
	_bottom_panel = VBoxContainer.new()
	_bottom_panel.custom_minimum_size.y = 300
	
	var header := Label.new()
	header.text = "🔗 信号地图生成器"
	header.add_theme_font_size_override("font_size", 18)
	_bottom_panel.add_child(header)
	
	var btn_bar := HBoxContainer.new()
	var analyze_btn := Button.new()
	analyze_btn.text = "🔍 分析场景"
	analyze_btn.pressed.connect(_analyze_current_scene)
	btn_bar.add_child(analyze_btn)
	
	var mermaid_btn := Button.new()
	mermaid_btn.text = "📊 生成Mermaid图"
	mermaid_btn.pressed.connect(_generate_mermaid)
	btn_bar.add_child(mermaid_btn)
	
	var copy_btn := Button.new()
	copy_btn.text = "📋 复制报告"
	copy_btn.pressed.connect(_copy_report)
	btn_bar.add_child(copy_btn)
	
	_bottom_panel.add_child(btn_bar)
	
	var text_edit := TextEdit.new()
	text_edit.name = "OutputArea"
	text_edit.editable = false
	text_edit.wrap_mode = TextEdit.LINE_WRAPPING
	text_edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_bottom_panel.add_child(text_edit)
	
	var status := Label.new()
	status.name = "StatusLabel"
	status.text = "就绪"
	_bottom_panel.add_child(status)
	
	add_control_to_bottom_panel(_bottom_panel, "信号地图")


func _analyze_current_scene() -> void:
	var scene_root := _editor_interface.get_current_scene()
	if not scene_root:
		_update_status("没有打开的场景")
		return
	
	var connections := _analyze_signals_recursive(scene_root)
	var report := _format_connections(connections)
	
	_set_output(report)
	_update_status("分析完成: %d 个信号连接" % connections.size())


func _analyze_all_scenes() -> void:
	var report := "# 全场景信号连接分析\n\n"
	
	var scenes := _find_all_scenes()
	for scene_path in scenes:
		var packed_scene := load(scene_path) as PackedScene
		if not packed_scene:
			continue
		
		var instance := packed_scene.instantiate()
		var connections := _analyze_signals_recursive(instance)
		instance.queue_free()
		
		report += "## %s (%d 个连接)\n\n" % [scene_path, connections.size()]
		report += _format_connections(connections)
		report += "\n"
	
	_set_output(report)
	_update_status("全场景分析完成: %d 个场景" % scenes.size())


func _analyze_signals_recursive(node: Node) -> Array:
	var connections: Array = []
	
	# 收集当前节点的信号连接
	for signal_data in node.get_signal_connection_list("signal"):
		connections.append({
			"from_path": str(node.get_path()),
			"from_type": node.get_class(),
			"signal": "signal",
			"to_path": str(signal_data.callable.get_object().get_path()),
			"method": signal_data.callable.get_method()
		})
	
	# 遍历所有信号
	var signal_names := node.get_signal_list()
	for sig in signal_names:
		var sig_name: String = sig["name"]
		if sig_name == "script_changed":
			continue
		var sig_connections := node.get_signal_connection_list(sig_name)
		for conn in sig_connections:
			var target := conn.callable.get_object() as Node
			if target:
				connections.append({
					"from_path": str(node.get_path()),
					"from_type": node.get_class(),
					"signal": sig_name,
					"to_path": str(target.get_path()),
					"method": conn.callable.get_method()
				})
	
	# 递归子节点
	for child in node.get_children():
		connections.append_array(_analyze_signals_recursive(child))
	
	return connections


func _generate_mermaid() -> void:
	var scene_root := _editor_interface.get_current_scene()
	if not scene_root:
		_update_status("没有打开的场景")
		return
	
	var connections := _analyze_signals_recursive(scene_root)
	
	var mermaid := "graph TD\n"
	var node_ids: Dictionary = {}
	var id_counter := 0
	
	for conn in connections:
		var from: String = conn["from_path"]
		var to: String = conn["to_path"]
		
		if not node_ids.has(from):
			node_ids[from] = "N%d" % id_counter
			id_counter += 1
		if not node_ids.has(to):
			node_ids[to] = "N%d" % id_counter
			id_counter += 1
		
		mermaid += "    %s[\"%s\"] -->|%s::%s()| %s[\"%s\"]\n" % [
			node_ids[from], from.get_file(),
			conn["signal"], conn["method"],
			node_ids[to], to.get_file()
		]
	
	_set_output(mermaid)
	_update_status("Mermaid图已生成 (%d 个连接)" % connections.size())


func _format_connections(connections: Array) -> String:
	var report := ""
	for conn in connections:
		report += "- `%s` (%s) **%s** → `%s` .%s()\n" % [
			conn["from_path"], conn["from_type"],
			conn["signal"],
			conn["to_path"], conn["method"]
		]
	return report


func _find_all_scenes() -> Array:
	var result: Array = []
	var dir := DirAccess.open("res://")
	if not dir:
		return result
	_find_scenes_recursive(dir, "res://", result)
	return result


func _find_scenes_recursive(dir: DirAccess, path: String, result: Array) -> void:
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		var full_path := path.path_join(file_name)
		if dir.current_is_dir():
			if not file_name.begins_with("."):
				var sub := DirAccess.open(full_path)
				if sub:
					_find_scenes_recursive(sub, full_path, result)
		elif file_name.ends_with(".tscn"):
			result.append(full_path)
		file_name = dir.get_next()


func _set_output(text: String) -> void:
	if _bottom_panel:
		var area := _bottom_panel.get_node_or_null("OutputArea") as TextEdit
		if area:
			area.text = text


func _copy_report() -> void:
	if _bottom_panel:
		var area := _bottom_panel.get_node_or_null("OutputArea") as TextEdit
		if area:
			DisplayServer.clipboard_set(area.text)
			_update_status("已复制到剪贴板")


func _update_status(text: String) -> void:
	if _bottom_panel and _bottom_panel.has_node("StatusLabel"):
		_bottom_panel.get_node("StatusLabel").text = text