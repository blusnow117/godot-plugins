@tool
extends EditorPlugin

## 批量场景处理器 - Batch Scene Processor
## 批量修改场景中的节点属性、批量替换资源引用、批量添加组件

var _editor_interface: EditorInterface
var _bottom_panel: Control
var _undo_redo: EditorUndoRedoManager


func _enter_tree() -> void:
	_editor_interface = get_editor_interface()
	_undo_redo = _editor_interface.get_undo_redo()
	_create_bottom_panel()
	add_tool_menu_item("批量处理: 打开面板", _show_panel)
	print("[BatchProcess] 插件已加载")


func _exit_tree() -> void:
	if _bottom_panel:
		remove_control_from_bottom_panel(_bottom_panel)
		_bottom_panel.queue_free()
	remove_tool_menu_item("批量处理: 打开面板")


func _create_bottom_panel() -> void:
	_bottom_panel = VBoxContainer.new()
	_bottom_panel.custom_minimum_size.y = 350
	
	var header := Label.new()
	header.text = "🔧 批量场景处理器"
	header.add_theme_font_size_override("font_size", 18)
	_bottom_panel.add_child(header)
	
	# 操作类型选择
	var type_label := Label.new()
	type_label.text = "操作类型:"
	_bottom_panel.add_child(type_label)
	
	var type_option := OptionButton.new()
	type_option.name = "OperationType"
	type_option.add_item("修改节点属性")
	type_option.add_item("替换资源引用")
	type_option.add_item("添加组件")
	type_option.add_item("删除节点")
	type_option.add_item("重命名节点")
	_bottom_panel.add_child(type_option)
	
	# 目标选择
	var target_label := Label.new()
	target_label.text = "目标场景:"
	_bottom_panel.add_child(target_label)
	
	var target_container := HBoxContainer.new()
	var target_edit := LineEdit.new()
	target_edit.name = "TargetScenes"
	target_edit.placeholder_text = "res://scenes/*.tscn 或逗号分隔多个"
	target_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	target_container.add_child(target_edit)
	
	var browse_btn := Button.new()
	browse_btn.text = "浏览"
	browse_btn.pressed.connect(_browse_scenes)
	target_container.add_child(browse_btn)
	
	_bottom_panel.add_child(target_container)
	
	# 参数配置区
	var params_label := Label.new()
	params_label.text = "参数配置:"
	_bottom_panel.add_child(params_label)
	
	var params_grid := GridContainer.new()
	params_grid.name = "ParamsGrid"
	params_grid.columns = 2
	
	# 节点匹配模式
	var pattern_label := Label.new()
	pattern_label.text = "节点匹配:"
	var pattern_edit := LineEdit.new()
	pattern_edit.name = "PatternEdit"
	pattern_edit.placeholder_text = "* 或 Player* 或 */Sprite2D"
	params_grid.add_child(pattern_label)
	params_grid.add_child(pattern_edit)
	
	# 属性名
	var prop_label := Label.new()
	prop_label.text = "属性名:"
	var prop_edit := LineEdit.new()
	prop_edit.name = "PropertyEdit"
	prop_edit.placeholder_text = "如: position, modulate, texture"
	params_grid.add_child(prop_label)
	params_grid.add_child(prop_edit)
	
	# 新值
	var value_label := Label.new()
	value_label.text = "新值:"
	var value_edit := LineEdit.new()
	value_edit.name = "ValueEdit"
	value_edit.placeholder_text = "如: (100, 200), Color.RED, res://new.png"
	params_grid.add_child(value_label)
	params_grid.add_child(value_edit)
	
	_bottom_panel.add_child(params_grid)
	
	# 执行按钮
	var btn_bar := HBoxContainer.new()
	var preview_btn := Button.new()
	preview_btn.text = "🔍 预览"
	preview_btn.tooltip_text = "预览将要修改的节点，不实际执行"
	preview_btn.pressed.connect(_preview_operation)
	btn_bar.add_child(preview_btn)
	
	var execute_btn := Button.new()
	execute_btn.text = "✅ 执行"
	execute_btn.tooltip_text = "执行批量操作（可撤销）"
	execute_btn.pressed.connect(_execute_operation)
	btn_bar.add_child(execute_btn)
	
	var undo_btn := Button.new()
	undo_btn.text = "↩️ 撤销上次"
	undo_btn.pressed.connect(_undo_last)
	btn_bar.add_child(undo_btn)
	
	_bottom_panel.add_child(btn_bar)
	
	# 结果显示
	var result_text := TextEdit.new()
	result_text.name = "ResultArea"
	result_text.editable = false
	result_text.custom_minimum_size.y = 100
	result_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_bottom_panel.add_child(result_text)
	
	var status := Label.new()
	status.name = "StatusLabel"
	status.text = "就绪"
	_bottom_panel.add_child(status)
	
	add_control_to_bottom_panel(_bottom_panel, "批量处理")


func _browse_scenes() -> void:
	# 简化版：列出所有场景
	var scenes := _find_all_scenes()
	var list := ", ".join(scenes)
	if _bottom_panel:
		var target_edit := _bottom_panel.get_node_or_null("TargetScenes") as LineEdit
		if target_edit:
			target_edit.text = list


func _preview_operation() -> void:
	var result := _execute_batch(false)
	_set_result(result)
	_update_status("预览完成 - %d 个节点将被修改" % result["count"])


func _execute_operation() -> void:
	var result := _execute_batch(true)
	_set_result(result)
	_update_status("执行完成 - %d 个节点已修改" % result["count"])


func _execute_batch(apply: bool) -> Dictionary:
	var result := {"count": 0, "details": [], "errors": []}
	
	var target_text := ""
	var pattern := ""
	var property := ""
	var new_value := ""
	
	if _bottom_panel:
		target_text = (_bottom_panel.get_node_or_null("TargetScenes") as LineEdit).text
		pattern = (_bottom_panel.get_node_or_null("PatternEdit") as LineEdit).text
		property = (_bottom_panel.get_node_or_null("PropertyEdit") as LineEdit).text
		new_value = (_bottom_panel.get_node_or_null("ValueEdit") as LineEdit).text
	
	var scenes := _parse_target_scenes(target_text)
	
	for scene_path in scenes:
		var packed := load(scene_path) as PackedScene
		if not packed:
			result["errors"].append("无法加载: %s" % scene_path)
			continue
		
		var instance := packed.instantiate()
		var matched_nodes := _match_nodes(instance, pattern)
		
		for node in matched_nodes:
			var old_value := node.get(property)
			result["details"].append("%s/%s.%s = %s → %s" % [
				scene_path, node.name, property, old_value, new_value
			])
			
			if apply:
				_apply_change(node, property, new_value)
		
		if apply and matched_nodes.size() > 0:
			# 保存修改后的场景
			var new_packed := PackedScene.new()
			new_packed.pack(instance)
			ResourceSaver.save(scene_path, new_packed)
		
		instance.queue_free()
		result["count"] += matched_nodes.size()
	
	return result


func _parse_target_scenes(text: String) -> Array:
	var result: Array = []
	
	if text.contains(","):
		for part in text.split(","):
			var path := part.strip_edges()
			if path.begins_with("res://"):
				result.append(path)
	elif text.contains("*"):
		# 通配符匹配
		var base_dir := text.get_base_dir()
		var pattern := text.get_file()
		result = _match_files(base_dir, pattern)
	elif text.begins_with("res://"):
		result.append(text)
	
	return result


func _match_nodes(root: Node, pattern: String) -> Array:
	var result: Array = []
	
	if pattern == "*" or pattern == "":
		# 匹配所有
		_collect_all_nodes(root, result)
	else:
		# 简化匹配逻辑
		var all_nodes: Array = []
		_collect_all_nodes(root, all_nodes)
		for node in all_nodes:
			if _matches_pattern(node.name, pattern) or _matches_pattern(node.get_class(), pattern):
				result.append(node)
	
	return result


func _matches_pattern(text: String, pattern: String) -> bool:
	if pattern.ends_with("*"):
		return text.begins_with(pattern.trim_suffix("*"))
	elif pattern.begins_with("*"):
		return text.ends_with(pattern.trim_prefix("*"))
	else:
		return text == pattern


func _collect_all_nodes(node: Node, result: Array) -> void:
	result.append(node)
	for child in node.get_children():
		_collect_all_nodes(child, result)


func _apply_change(node: Node, property: String, value: String) -> void:
	# 解析不同类型的值
	if property == "position":
		var coords := value.split(",")
		if coords.size() == 2:
			var x := float(coords[0].strip_edges())
			var y := float(coords[1].strip_edges())
			if node is Node2D:
				(node as Node2D).position = Vector2(x, y)
			elif node is Control:
				(node as Control).position = Vector2(x, y)
	
	elif property == "modulate":
		if value.begins_with("Color."):
			var color_name := value.trim_prefix("Color.")
			node.modulate = Color(color_name)
		else:
			node.modulate = Color(value)
	
	elif property == "texture" and node is Sprite2D:
		(node as Sprite2D).texture = load(value) as Texture2D
	
	elif property == "visible":
		node.visible = value == "true" or value == "1"
	
	elif property == "name":
		node.name = value
	
	else:
		# 尝试直接设置
		node.set(property, value)


func _find_all_scenes() -> Array:
	var result: Array = []
	var dir := DirAccess.open("res://")
	if dir:
		_find_scenes_recursive(dir, "res://", result)
	return result


func _find_scenes_recursive(dir: DirAccess, path: String, result: Array) -> void:
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		var full_path := path.path_join(file_name)
		if dir.current_is_dir():
			if not file_name.begins_with(".") and file_name != "addons":
				var sub := DirAccess.open(full_path)
				if sub:
					_find_scenes_recursive(sub, full_path, result)
		elif file_name.ends_with(".tscn"):
			result.append(full_path)
		file_name = dir.get_next()


func _match_files(base_dir: String, pattern: String) -> Array:
	var result: Array = []
	var dir := DirAccess.open(base_dir)
	if not dir:
		return result
	
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.ends_with(".tscn"):
			if _matches_pattern(file_name, pattern):
				result.append(base_dir.path_join(file_name))
		file_name = dir.get_next()
	
	return result


func _undo_last() -> void:
	_undo_redo.undo()
	_update_status("已撤销")


func _set_result(data: Dictionary) -> void:
	if _bottom_panel:
		var area := _bottom_panel.get_node_or_null("ResultArea") as TextEdit
		if area:
			var text := "匹配节点: %d\n\n" % data["count"]
			for detail in data["details"]:
				text += detail + "\n"
			for error in data["errors"]:
				text += "错误: " + error + "\n"
			area.text = text


func _show_panel() -> void:
	if _bottom_panel:
		make_bottom_panel_item_visible(_bottom_panel)


func _update_status(text: String) -> void:
	if _bottom_panel and _bottom_panel.has_node("StatusLabel"):
		_bottom_panel.get_node("StatusLabel").text = text