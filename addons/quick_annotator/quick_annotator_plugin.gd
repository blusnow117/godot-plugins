@tool
extends EditorPlugin

## 快速节点注释器 - Quick Node Annotator
## 为场景节点添加结构化注释标签，支持自定义模板和批量标注
## 注释以节点 metadata 存储，不侵入场景文件结构

# --- 常量 ---
const META_KEY := "annotator_data"
const META_VERSION := "annotator_version"
const CURRENT_VERSION := 2

const TEMPLATE_DIR := "user://annotator_templates/"

# --- 内置模板 ---
const BUILTIN_TEMPLATES := {
	"通用": {
		"fields": [
			{"key": "purpose", "label": "用途", "type": "line_edit", "placeholder": "这个节点做什么？"},
			{"key": "notes", "label": "备注", "type": "text_edit", "placeholder": "补充说明"},
		],
		"color": "#4FC3F7"
	},
	"UI组件": {
		"fields": [
			{"key": "ui_type", "label": "UI类型", "type": "line_edit", "placeholder": "如: 按钮/面板/弹窗"},
			{"key": "linked_scene", "label": "关联场景", "type": "line_edit", "placeholder": "关联的场景路径"},
			{"key": "notes", "label": "备注", "type": "text_edit", "placeholder": "交互逻辑说明"},
		],
		"color": "#81C784"
	},
	"角色": {
		"fields": [
			{"key": "character_id", "label": "角色ID", "type": "line_edit", "placeholder": "唯一标识符"},
			{"key": "character_name", "label": "角色名", "type": "line_edit", "placeholder": "显示名称"},
			{"key": "role", "label": "角色类型", "type": "line_edit", "placeholder": "如: 玩家/NPC/Boss"},
			{"key": "notes", "label": "备注", "type": "text_edit", "placeholder": "AI行为或特殊说明"},
		],
		"color": "#FFB74D"
	},
	"碰撞体": {
		"fields": [
			{"key": "layer_purpose", "label": "图层用途", "type": "line_edit", "placeholder": "如: 玩家碰撞/环境碰撞"},
			{"key": "mask_purpose", "label": "遮罩用途", "type": "line_edit", "placeholder": "需要检测的对象"},
			{"key": "notes", "label": "备注", "type": "text_edit", "placeholder": "特殊碰撞逻辑"},
		],
		"color": "#E57373"
	},
	"性能标记": {
		"fields": [
			{"key": "perf_concern", "label": "性能关注点", "type": "line_edit", "placeholder": "如: 大量子节点/频繁更新"},
			{"key": "optimization", "label": "优化方案", "type": "text_edit", "placeholder": "已做或计划做的优化"},
			{"key": "priority", "label": "优先级", "type": "line_edit", "placeholder": "高/中/低"},
		],
		"color": "#F06292"
	},
}

# --- 内部状态 ---
var _editor_interface: EditorInterface
var _selection: EditorSelection
var _bottom_panel: Control
var _templates: Dictionary = {}  ## 自定义模板缓存
var _undo_redo: EditorUndoRedoManager


func _enter_tree() -> void:
	_editor_interface = get_editor_interface()
	_selection = _editor_interface.get_selection()
	_undo_redo = _editor_interface.get_undo_redo()
	
	# 初始化模板目录
	DirAccess.make_dir_recursive_absolute(TEMPLATE_DIR)
	
	# 加载自定义模板
	_load_custom_templates()
	
	# 创建底部面板
	_create_bottom_panel()
	
	# 连接信号
	_selection.selection_changed.connect(_on_selection_changed)
	scene_changed.connect(_on_scene_changed)
	
	# 注册菜单
	add_tool_menu_item("导出场景注释报告", _export_report)
	add_tool_menu_item("管理注释模板", _manage_templates)
	
	print("[Annotator] 插件已加载 - %d 个内置模板, %d 个自定义模板" % [
		BUILTIN_TEMPLATES.size(), _templates.size()
	])


func _exit_tree() -> void:
	if _bottom_panel:
		remove_control_from_bottom_panel(_bottom_panel)
		_bottom_panel.queue_free()
	
	if _selection:
		_selection.selection_changed.disconnect(_on_selection_changed)
	
	remove_tool_menu_item("导出场景注释报告")
	remove_tool_menu_item("管理注释模板")
	
	print("[Annotator] 插件已卸载")


# ============================================================
# 底部面板 UI
# ============================================================

func _create_bottom_panel() -> void:
	_bottom_panel = VBoxContainer.new()
	_bottom_panel.name = "QuickAnnotatorPanel"
	_bottom_panel.custom_minimum_size.y = 200
	
	# --- 标题栏 ---
	var header := HBoxContainer.new()
	var title_label := Label.new()
	title_label.text = "📝 节点注释器"
	title_label.add_theme_font_size_override("font_size", 18)
	header.add_child(title_label)
	
	header.add_child(HSeparator.new())
	
	var version_label := Label.new()
	version_label.text = "v1.0"
	version_label.modulate.a = 0.5
	header.add_child(version_label)
	
	_bottom_panel.add_child(header)
	_bottom_panel.add_child(HSeparator.new())
	
	# --- 模板选择 ---
	var template_hbox := HBoxContainer.new()
	var tmpl_label := Label.new()
	tmpl_label.text = "模板: "
	tmpl_label.custom_minimum_size.x = 60
	template_hbox.add_child(tmpl_label)
	
	var tmpl_option := OptionButton.new()
	tmpl_option.name = "TemplateOption"
	for tmpl_name in BUILTIN_TEMPLATES.keys():
		tmpl_option.add_item(tmpl_name)
	for tmpl_name in _templates.keys():
		tmpl_option.add_item("📋 " + tmpl_name)  # 自定义模板加图标区分
	tmpl_option.item_selected.connect(_on_template_selected)
	template_hbox.add_child(tmpl_option)
	
	var refresh_btn := Button.new()
	refresh_btn.text = "🔄"
	refresh_btn.tooltip_text = "刷新模板列表"
	refresh_btn.pressed.connect(func():
		_load_custom_templates()
		_refresh_template_options()
	)
	template_hbox.add_child(refresh_btn)
	
	_bottom_panel.add_child(template_hbox)
	
	# --- 注释内容区域 ---
	var scroll := ScrollContainer.new()
	scroll.name = "AnnotationScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	
	var fields_container := VBoxContainer.new()
	fields_container.name = "FieldsContainer"
	scroll.add_child(fields_container)
	
	_bottom_panel.add_child(scroll)
	
	# --- 操作按钮栏 ---
	var btn_bar := HBoxContainer.new()
	
	var apply_btn := Button.new()
	apply_btn.text = "✅ 应用到选中节点"
	apply_btn.tooltip_text = "将注释保存到当前选中的节点"
	apply_btn.pressed.connect(_apply_annotation)
	btn_bar.add_child(apply_btn)
	
	var batch_btn := Button.new()
	batch_btn.text = "📦 批量应用到子树"
	batch_btn.tooltip_text = "将注释应用到选中节点及其所有子节点"
	batch_btn.pressed.connect(_batch_apply)
	btn_bar.add_child(batch_btn)
	
	var clear_btn := Button.new()
	clear_btn.text = "🗑️ 清除注释"
	clear_btn.tooltip_text = "移除选中节点的注释"
	clear_btn.pressed.connect(_clear_annotation)
	btn_bar.add_child(clear_btn)
	
	btn_bar.add_child(HSpacer.new())
	
	var export_btn := Button.new()
	export_btn.text = "📄 导出报告"
	export_btn.tooltip_text = "导出当前场景的所有注释"
	export_btn.pressed.connect(_export_report)
	btn_bar.add_child(export_btn)
	
	_bottom_panel.add_child(btn_bar)
	
	# --- 选中节点信息 ---
	var info_label := Label.new()
	info_label.name = "InfoLabel"
	info_label.text = "选中 0 个节点"
	info_label.modulate.a = 0.7
	_bottom_panel.add_child(info_label)
	
	add_control_to_bottom_panel(_bottom_panel, "节点注释器")
	
	# 默认显示第一个模板
	if tmpl_option.item_count > 0:
		tmpl_option.selected = 0
		_on_template_selected(0)


# ============================================================
# 模板管理
# ============================================================

func _load_custom_templates() -> void:
	_templates.clear()
	
	var dir := DirAccess.open(TEMPLATE_DIR)
	if not dir:
		return
	
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if file_name.ends_with(".json"):
			var path := TEMPLATE_DIR + file_name
			var json := JSON.new()
			if json.parse(FileAccess.get_file_as_string(path)) == OK:
				_templates[file_name.get_basename()] = json.data
		file_name = dir.get_next()
	dir.list_dir_end()


func _save_custom_template(name: String, template_data: Dictionary) -> bool:
	var path := TEMPLATE_DIR + name + ".json"
	var json_string := JSON.stringify(template_data, "\t")
	return FileAccess.open(path, FileAccess.WRITE).store_string(json_string) == OK


func _refresh_template_options() -> void:
	if not _bottom_panel:
		return
	var option := _bottom_panel.get_node_or_null("TemplateOption") as OptionButton
	if not option:
		return
	
	var current := option.selected
	option.clear()
	for tmpl_name in BUILTIN_TEMPLATES.keys():
		option.add_item(tmpl_name)
	for tmpl_name in _templates.keys():
		option.add_item("📋 " + tmpl_name)
	if current < option.item_count:
		option.selected = current


func _get_current_template() -> Dictionary:
	if not _bottom_panel:
		return BUILTIN_TEMPLATES["通用"]
	
	var option := _bottom_panel.get_node_or_null("TemplateOption") as OptionButton
	if not option or option.selected < 0:
		return BUILTIN_TEMPLATES["通用"]
	
	var tmpl_name := option.get_item_text(option.selected)
	# 移除自定义模板前缀
	if tmpl_name.begins_with("📋 "):
		tmpl_name = tmpl_name.substr(3)
	
	if BUILTIN_TEMPLATES.has(tmpl_name):
		return BUILTIN_TEMPLATES[tmpl_name]
	elif _templates.has(tmpl_name):
		return _templates[tmpl_name]
	else:
		return BUILTIN_TEMPLATES["通用"]


# ============================================================
# UI 事件处理
# ============================================================

func _on_template_selected(index: int) -> void:
	var template := _get_current_template()
	_build_fields_ui(template)


func _build_fields_ui(template: Dictionary) -> void:
	if not _bottom_panel:
		return
	
	var container := _bottom_panel.get_node_or_null("AnnotationScroll/FieldsContainer")
	if not container:
		return
	
	# 清除旧字段
	for child in container.get_children():
		child.queue_free()
	
	# 颜色标签
	var color := template.get("color", "#FFFFFF")
	var color_rect := ColorRect.new()
	color_rect.custom_minimum_size.y = 3
	color_rect.color = Color(color)
	container.add_child(color_rect)
	
	# 构建字段
	var fields := template.get("fields", [])
	for field_data in fields:
		var field_container := HBoxContainer.new()
		
		var label := Label.new()
		label.text = field_data.get("label", "")
		label.custom_minimum_size.x = 80
		field_container.add_child(label)
		
		var field_type := field_data.get("type", "line_edit")
		var field: Control
		
		if field_type == "text_edit":
			var text_edit := TextEdit.new()
			text_edit.name = "field_" + field_data.get("key", "")
			text_edit.custom_minimum_size.y = 40
			text_edit.placeholder_text = field_data.get("placeholder", "")
			text_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			field = text_edit
		else:
			var line_edit := LineEdit.new()
			line_edit.name = "field_" + field_data.get("key", "")
			line_edit.placeholder_text = field_data.get("placeholder", "")
			line_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			field = line_edit
		
		field_container.add_child(field)
		container.add_child(field_container)


func _on_selection_changed() -> void:
	_update_info()
	_load_current_annotation()


func _on_scene_changed(_scene_root: Node) -> void:
	_update_info()


# ============================================================
# 注释读写
# ============================================================

func _get_field_values() -> Dictionary:
	var values := {}
	if not _bottom_panel:
		return values
	
	var container := _bottom_panel.get_node_or_null("AnnotationScroll/FieldsContainer")
	if not container:
		return values
	
	for child in container.get_children():
		if child.name.begins_with("field_"):
			var key := child.name.trim_prefix("field_")
			if child is LineEdit:
				values[key] = child.text
			elif child is TextEdit:
				values[key] = child.text
	
	return values


func _set_field_values(values: Dictionary) -> void:
	if not _bottom_panel:
		return
	
	var container := _bottom_panel.get_node_or_null("AnnotationScroll/FieldsContainer")
	if not container:
		return
	
	for child in container.get_children():
		if child.name.begins_with("field_"):
			var key := child.name.trim_prefix("field_")
			if values.has(key):
				if child is LineEdit:
					child.text = str(values[key])
				elif child is TextEdit:
					child.text = str(values[key])


func _apply_annotation() -> void:
	var selected := _selection.get_selected_nodes()
	if selected.is_empty():
		_update_info("没有选中任何节点")
		return
	
	var template := _get_current_template()
	var template_name := "通用"
	if not _bottom_panel:
		return
	var option := _bottom_panel.get_node_or_null("TemplateOption") as OptionButton
	if option and option.selected >= 0:
		template_name = option.get_item_text(option.selected)
	
	var field_values := _get_field_values()
	
	# 过滤空值
	var filtered := {}
	for key in field_values:
		if field_values[key].strip_edges() != "":
			filtered[key] = field_values[key]
	
	if filtered.is_empty():
		_update_info("注释为空，未保存")
		return
	
	_undo_redo.create_action("添加节点注释")
	
	for node in selected:
		var annotation := {
			"template": template_name,
			"fields": filtered,
			"timestamp": Time.get_datetime_string_from_system(),
			"author": OS.get_environment("USERNAME") if OS.has_environment("USERNAME") else "unknown",
		}
		
		_undo_redo.add_do_property(node, META_KEY, annotation)
		_undo_redo.add_do_property(node, META_VERSION, CURRENT_VERSION)
		
		# 如果已有注释，撤销时恢复
		if node.has_meta(META_KEY):
			var old_data = node.get_meta(META_KEY)
			var old_ver = node.get_meta(META_VERSION)
			_undo_redo.add_undo_property(node, META_KEY, old_data)
			_undo_redo.add_undo_property(node, META_VERSION, old_ver)
		else:
			_undo_redo.add_undo_property(node, META_KEY, null)
			_undo_redo.add_undo_property(node, META_VERSION, null)
		
		node.set_meta(META_KEY, annotation)
		node.set_meta(META_VERSION, CURRENT_VERSION)
	
	_undo_redo.commit_action()
	_update_info("已保存注释到 %d 个节点" % selected.size())


func _batch_apply() -> void:
	var selected := _selection.get_selected_nodes()
	if selected.is_empty():
		_update_info("没有选中任何节点")
		return
	
	var template := _get_current_template()
	var template_name := "通用"
	if not _bottom_panel:
		return
	var option := _bottom_panel.get_node_or_null("TemplateOption") as OptionButton
	if option and option.selected >= 0:
		template_name = option.get_item_text(option.selected)
	
	var field_values := _get_field_values()
	var filtered := {}
	for key in field_values:
		if field_values[key].strip_edges() != "":
			filtered[key] = field_values[key]
	
	if filtered.is_empty():
		_update_info("注释为空，未保存")
		return
	
	var total_count := 0
	
	for node in selected:
		var all_nodes := _collect_children(node)
		all_nodes.append(node)  # 包含自身
		
		for child in all_nodes:
			var annotation := {
				"template": template_name,
				"fields": filtered,
				"timestamp": Time.get_datetime_string_from_system(),
				"author": OS.get_environment("USERNAME") if OS.has_environment("USERNAME") else "unknown",
			}
			child.set_meta(META_KEY, annotation)
			child.set_meta(META_VERSION, CURRENT_VERSION)
			total_count += 1
	
	_update_info("批量注释完成: %d 个节点" % total_count)


func _clear_annotation() -> void:
	var selected := _selection.get_selected_nodes()
	if selected.is_empty():
		_update_info("没有选中任何节点")
		return
	
	var count := 0
	_undo_redo.create_action("清除节点注释")
	
	for node in selected:
		if node.has_meta(META_KEY):
			var old_data = node.get_meta(META_KEY)
			var old_ver = node.get_meta(META_VERSION)
			_undo_redo.add_undo_property(node, META_KEY, old_data)
			_undo_redo.add_undo_property(node, META_VERSION, old_ver)
			
			node.remove_meta(META_KEY)
			node.remove_meta(META_VERSION)
			count += 1
	
	_undo_redo.commit_action()
	_set_field_values({})
	_update_info("已清除 %d 个节点的注释" % count)


func _load_current_annotation() -> void:
	var selected := _selection.get_selected_nodes()
	if selected.size() != 1:
		return
	
	var node := selected[0]
	if not node.has_meta(META_KEY):
		_set_field_values({})
		return
	
	var data: Dictionary = node.get_meta(META_KEY)
	var fields: Dictionary = data.get("fields", {})
	_set_field_values(fields)
	
	# 切换到对应模板
	if data.has("template") and _bottom_panel:
		var option := _bottom_panel.get_node_or_null("TemplateOption") as OptionButton
		if option:
			for i in range(option.item_count):
				if option.get_item_text(i) == data["template"]:
					option.selected = i
					_on_template_selected(i)
					break


# ============================================================
# 报告导出
# ============================================================

func _export_report() -> void:
	var scene_root := _editor_interface.get_current_scene()
	if not scene_root:
		_update_info("没有打开的场景")
		return
	
	var report := _generate_report(scene_root)
	var output_path := "user://annotation_report_%s.md" % Time.get_ticks_msec()
	
	var file := FileAccess.open(output_path, FileAccess.WRITE)
	if not file:
		_update_info("无法创建报告文件")
		return
	
	file.store_string(report)
	file.close()
	
	_update_info("报告已导出: " + output_path)
	
	# 同时在输出面板显示
	print("\n" + "=" .repeat(60))
	print(report)
	print("=" .repeat(60) + "\n")


func _generate_report(root: Node) -> String:
	var lines: Array[String] = []
	
	lines.append("# 场景注释报告")
	lines.append("")
	lines.append("**场景**: %s" % root.scene_file_path if root.scene_file_path else "未保存")
	lines.append("**生成时间**: %s" % Time.get_datetime_string_from_system())
	lines.append("**节点总数**: %d" % _collect_children(root).size())
	lines.append("")
	
	# 收集所有有注释的节点
	var annotated := _collect_annotated_nodes(root)
	
	if annotated.is_empty():
		lines.append("⚠️ 没有找到任何注释节点。")
	else:
		lines.append("## 注释列表 (%d)" % annotated.size())
		lines.append("")
		
		for entry in annotated:
			var node: Node = entry["node"]
			var data: Dictionary = entry["data"]
			
			lines.append("### %s" % node.name)
			lines.append("- **路径**: `%s`" % node.get_path())
			lines.append("- **类型**: %s" % node.get_class())
			lines.append("- **模板**: %s" % data.get("template", "未知"))
			lines.append("- **时间**: %s" % data.get("timestamp", "未知"))
			lines.append("- **作者**: %s" % data.get("author", "未知"))
			lines.append("")
			
			var fields: Dictionary = data.get("fields", {})
			if not fields.is_empty():
				var field_names: Array = BUILTIN_TEMPLATES.get(
					data.get("template", "通用"), {}
				).get("fields", [])
				
				for field_data in field_names:
					var key: String = field_data.get("key", "")
					var label: String = field_data.get("label", key)
					if fields.has(key) and fields[key] != "":
						lines.append("- **%s**: %s" % [label, fields[key]])
				
				lines.append("")
	
	return "".join(lines)


# ============================================================
# 辅助方法
# ============================================================

func _collect_children(root: Node) -> Array[Node]:
	var result: Array[Node] = []
	_collect_recursive(root, result)
	return result


func _collect_recursive(node: Node, result: Array[Node]) -> void:
	result.append(node)
	for child in node.get_children():
		_collect_recursive(child, result)


func _collect_annotated_nodes(root: Node) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var all_nodes := _collect_children(root)
	
	for node in all_nodes:
		if node.has_meta(META_KEY):
			result.append({
				"node": node,
				"data": node.get_meta(META_KEY) as Dictionary
			})
	
	return result


func _update_info() -> void:
	var selected := _selection.get_selected_nodes()
	var text := "选中 %d 个节点" % selected.size()
	
	# 统计有注释的节点
	var annotated := 0
	for node in selected:
		if node.has_meta(META_KEY):
			annotated += 1
	
	if annotated > 0:
		text += " | %d 个有注释" % annotated
	
	_update_info(text)


func _update_info(text: String) -> void:
	if _bottom_panel and _bottom_panel.has_node("InfoLabel"):
		_bottom_panel.get_node("InfoLabel").text = text


func _manage_templates() -> void:
	_update_info("模板管理: 自定义模板保存在 %s (JSON格式)" % TEMPLATE_DIR)
	# 简单提示，实际可通过对话框实现
	if _bottom_panel:
		make_bottom_panel_item_visible(_bottom_panel)
