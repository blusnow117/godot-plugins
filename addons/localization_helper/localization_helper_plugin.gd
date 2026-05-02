@tool
extends EditorPlugin

## 本地化助手 - Localization Helper
## 自动提取项目中的可翻译字符串，生成PO模板，支持导入导出

const SETTINGS_PATH := "user://l10n_helper_settings.cfg"
const DEFAULT_OUTPUT_DIR := "res://locales/"
const POT_FILE := "messages.pot"

var _editor_interface: EditorInterface
var _bottom_panel: Control
var _extracted_strings: Dictionary = {}  # {key: {source: path, line: int, context: str}}

# 支持的字符串模式
const PATTERNS := [
	# tr() 函数
	{regex = r'tr\("([^"]+)"\)', group = 1},
	{regex = r"tr\('([^']+)'\)", group = 1},
	# tr_n() 函数
	{regex = r'tr_n\("([^"]+)"', group = 1},
	{regex = r"tr_n\('([^']+)'", group = 1},
	# RTR 宏
	{regex = R'RTR\("([^"]+)"\)', group = 1},
	{regex = R"RTR\('([^']+)'\)", group = 1},
	# export var 注释标记
	{regex = r'@export var \w+: String = "([^"]+)"', group = 1},
	# Label/RichTextLabel 节点的 text 属性（场景文件）
	{regex = r'text = "([^"]+)"', group = 1, scene_only = true},
]

# 过滤模式（排除无需翻译的字符串）
const FILTER_PATTERNS := [
	r'^\s*$',           # 空白字符串
	r'^[0-9\.]+$',      # 纯数字
	r'^[a-zA-Z0-9_]+$', # 纯变量名（可能）
	r'^res://',         # 资源路径
	r'^user://',        # 用户路径
]


func _enter_tree() -> void:
	_editor_interface = get_editor_interface()
	
	_create_bottom_panel()
	
	add_tool_menu_item("本地化: 提取字符串", _extract_all_strings)
	add_tool_menu_item("本地化: 生成POT模板", _generate_pot)
	add_tool_menu_item("本地化: 导出CSV", _export_csv)
	add_tool_menu_item("本地化: 导入CSV", _import_csv)
	
	print("[L10nHelper] 插件已加载")


func _exit_tree() -> void:
	if _bottom_panel:
		remove_control_from_bottom_panel(_bottom_panel)
		_bottom_panel.queue_free()
	
	remove_tool_menu_item("本地化: 提取字符串")
	remove_tool_menu_item("本地化: 生成POT模板")
	remove_tool_menu_item("本地化: 导出CSV")
	remove_tool_menu_item("本地化: 导入CSV")


func _create_bottom_panel() -> void:
	_bottom_panel = VBoxContainer.new()
	_bottom_panel.name = "L10nHelperPanel"
	_bottom_panel.custom_minimum_size.y = 300
	
	# 标题
	var header := Label.new()
	header.text = "🌐 本地化助手"
	header.add_theme_font_size_override("font_size", 18)
	_bottom_panel.add_child(header)
	
	# 操作按钮
	var btn_bar := HBoxContainer.new()
	
	var extract_btn := Button.new()
	extract_btn.text = "🔍 扫描项目"
	extract_btn.tooltip_text = "扫描项目中所有可翻译字符串"
	extract_btn.pressed.connect(_extract_all_strings)
	btn_bar.add_child(extract_btn)
	
	var pot_btn := Button.new()
	pot_btn.text = "📝 生成POT"
	pot_btn.tooltip_text = "生成GNU gettext模板文件"
	pot_btn.pressed.connect(_generate_pot)
	btn_bar.add_child(pot_btn)
	
	var csv_btn := Button.new()
	csv_btn.text = "📊 导出CSV"
	csv_btn.tooltip_text = "导出为CSV格式，方便翻译协作"
	csv_btn.pressed.connect(_export_csv)
	btn_bar.add_child(csv_btn)
	
	var import_btn := Button.new()
	import_btn.text = "📥 导入CSV"
	import_btn.tooltip_text = "从CSV导入翻译"
	import_btn.pressed.connect(_import_csv)
	btn_bar.add_child(import_btn)
	
	btn_bar.add_child(HSeparator.new())
	
	var report_btn := Button.new()
	report_btn.text = "📄 生成报告"
	report_btn.tooltip_text = "生成翻译进度报告"
	report_btn.pressed.connect(_generate_report)
	btn_bar.add_child(report_btn)
	
	_bottom_panel.add_child(btn_bar)
	
	# 字符串列表
	var list_label := Label.new()
	list_label.text = "提取的字符串:"
	_bottom_panel.add_child(list_label)
	
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	
	var string_list := ItemList.new()
	string_list.name = "StringList"
	string_list.allow_reselect = true
	string_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(string_list)
	
	_bottom_panel.add_child(scroll)
	
	# 状态栏
	var status := Label.new()
	status.name = "StatusLabel"
	status.text = "就绪 - 点击「扫描项目」开始"
	_bottom_panel.add_child(status)
	
	add_control_to_bottom_panel(_bottom_panel, "本地化")


# ============================================================
# 字符串提取
# ============================================================

func _extract_all_strings() -> void:
	_extracted_strings.clear()
	_update_status("正在扫描项目...")
	
	# 扫描所有脚本文件
	var scripts := _find_all_files("res://", ["gd"])
	for script_path in scripts:
		_extract_from_script(script_path)
	
	# 扫描所有场景文件
	var scenes := _find_all_files("res://", ["tscn"])
	for scene_path in scenes:
		_extract_from_scene(scene_path)
	
	# 更新UI
	_update_string_list()
	_update_status("扫描完成，找到 %d 个可翻译字符串" % _extracted_strings.size())
	
	print("[L10nHelper] 提取完成: %d 个字符串" % _extracted_strings.size())


func _find_all_files(root: String, extensions: Array) -> Array:
	var result: Array = []
	var dir := DirAccess.open(root)
	if not dir:
		return result
	
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		var full_path := root.path_join(file_name)
		if dir.current_is_dir():
			if not file_name.begins_with(".") and file_name != "addons":
				result.append_array(_find_all_files(full_path, extensions))
		else:
			var ext := file_name.get_extension()
			if ext in extensions:
				result.append(full_path)
		file_name = dir.get_next()
	dir.list_dir_end()
	
	return result


func _extract_from_script(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.READ)
	if not file:
		return
	
	var content := file.get_as_text()
	var line_num := 0
	
	for line in content.split("\n"):
		line_num += 1
		for pattern_data in PATTERNS:
			if pattern_data.get("scene_only", false):
				continue
			
			var regex := RegEx.new()
			regex.compile(pattern_data["regex"])
			
			for match in regex.search_all(line):
				var string_key := match.get_string(pattern_data["group"])
				if _should_include(string_key):
					if not _extracted_strings.has(string_key):
						_extracted_strings[string_key] = {
							"sources": [],
							"context": ""
						}
					_extracted_strings[string_key]["sources"].append({
						"path": path,
						"line": line_num
					})


func _extract_from_scene(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.READ)
	if not file:
		return
	
	var content := file.get_as_text()
	var line_num := 0
	
	for line in content.split("\n"):
		line_num += 1
		
		# 检查是否是 Label/RichTextLabel/RadioButton 等节点
		if "[node name=" in line and ("Label" in line or "Button" in line or "RichTextLabel" in line):
			for pattern_data in PATTERNS:
				if not pattern_data.get("scene_only", false):
					continue
				
				var regex := RegEx.new()
				regex.compile(pattern_data["regex"])
				
				for match in regex.search_all(content):
					var string_key := match.get_string(pattern_data["group"])
					if _should_include(string_key):
						if not _extracted_strings.has(string_key):
							_extracted_strings[string_key] = {"sources": [], "context": ""}
						_extracted_strings[string_key]["sources"].append({
							"path": path,
							"line": line_num
						})


func _should_include(string_key: String) -> bool:
	# 过滤空字符串
	if string_key.strip_edges() == "":
		return false
	
	# 过滤匹配排除模式的字符串
	for pattern in FILTER_PATTERNS:
		var regex := RegEx.new()
		regex.compile(pattern)
		if regex.search(string_key):
			return false
	
	return true


# ============================================================
# POT 生成
# ============================================================

func _generate_pot() -> void:
	if _extracted_strings.is_empty():
		_extract_all_strings()
	
	var pot_path := DEFAULT_OUTPUT_DIR + POT_FILE
	DirAccess.make_dir_recursive_absolute(DEFAULT_OUTPUT_DIR)
	
	var content := "# Translation template for project\n"
	content += "# Generated by Localization Helper\n"
	content += "# %s\n\n" % Time.get_datetime_string_from_system()
	
	for key in _extracted_strings:
		var data: Dictionary = _extracted_strings[key]
		
		# 添加源文件注释
		for source in data["sources"]:
			content += "#: %s:%d\n" % [source["path"], source["line"]]
		
		# 添加上下文（如果有）
		if data["context"] != "":
			content += 'msgctxt "%s"\n' % data["context"]
		
		# 添加消息ID
		content += 'msgid "%s"\n' % key
		content += 'msgstr ""\n\n'
	
	var file := FileAccess.open(pot_path, FileAccess.WRITE)
	if file:
		file.store_string(content)
		_update_status("POT模板已生成: %s" % pot_path)
		print("[L10nHelper] POT已生成: %s (%d 条目)" % [pot_path, _extracted_strings.size()])
	else:
		_update_status("❌ 无法创建POT文件")


# ============================================================
# CSV 导入导出
# ============================================================

func _export_csv() -> void:
	if _extracted_strings.is_empty():
		_extract_all_strings()
	
	var csv_path := DEFAULT_OUTPUT_DIR + "translations.csv"
	
	var content := "key,source,zh_CN,en,ja\n"
	for key in _extracted_strings:
		var source := ""
		if _extracted_strings[key]["sources"].size() > 0:
			source = _extracted_strings[key]["sources"][0]["path"]
		content += '"%s","%s","","",""\n' % [key.replace('"', '""'), source]
	
	var file := FileAccess.open(csv_path, FileAccess.WRITE)
	if file:
		file.store_string(content)
		_update_status("CSV已导出: %s" % csv_path)
	else:
		_update_status("❌ 无法导出CSV")


func _import_csv() -> void:
	var csv_path := DEFAULT_OUTPUT_DIR + "translations.csv"
	if not FileAccess.file_exists(csv_path):
		_update_status("❌ 未找到CSV文件: %s" % csv_path)
		return
	
	var file := FileAccess.open(csv_path, FileAccess.READ)
	if not file:
		return
	
	# 跳过表头
	file.get_line()
	
	var translations: Dictionary = {}
	while not file.eof_reached():
		var line := file.get_line()
		var parts := _parse_csv_line(line)
		if parts.size() >= 3:
			translations[parts[0]] = {
				"zh_CN": parts[2] if parts.size() > 2 else "",
				"en": parts[3] if parts.size() > 3 else "",
				"ja": parts[4] if parts.size() > 4 else "",
			}
	
	# 生成PO文件
	for lang in ["zh_CN", "en", "ja"]:
		_generate_po(lang, translations)
	
	_update_status("CSV已导入，生成 %d 个PO文件" % 3)


func _parse_csv_line(line: String) -> Array:
	var result: Array = []
	var in_quotes := false
	var current := ""
	var i := 0
	
	while i < line.length():
		var c := line[i]
		if c == '"':
			if in_quotes and i + 1 < line.length() and line[i + 1] == '"':
				current += '"'
				i += 1
			else:
				in_quotes = not in_quotes
		elif c == ',' and not in_quotes:
			result.append(current)
			current = ""
		else:
			current += c
		i += 1
	
	result.append(current)
	return result


func _generate_po(lang: String, translations: Dictionary) -> void:
	var po_path := DEFAULT_OUTPUT_DIR + lang + ".po"
	
	var content := "# %s translation\n" % lang
	content += "msgid \"\"\n"
	content += "msgstr \"\"\n"
	content += '"Language: %s\\n"\n' % lang
	content += "\n"
	
	for key in translations:
		var trans: Dictionary = translations[key]
		if trans.has(lang) and trans[lang] != "":
			content += 'msgid "%s"\n' % key
			content += 'msgstr "%s"\n\n' % trans[lang]
	
	FileAccess.open(po_path, FileAccess.WRITE).store_string(content)
	print("[L10nHelper] PO已生成: %s" % po_path)


# ============================================================
# 报告生成
# ============================================================

func _generate_report() -> void:
	if _extracted_strings.is_empty():
		_extract_all_strings()
	
	var report := "# 本地化进度报告\n\n"
	report += "生成时间: %s\n\n" % Time.get_datetime_string_from_system()
	report += "## 统计信息\n\n"
	report += "- 可翻译字符串总数: %d\n" % _extracted_strings.size()
	report += "- 源文件数: %d\n\n" % _count_unique_sources()
	report += "## 字符串列表\n\n"
	
	for key in _extracted_strings:
		report += "- `%s` (%d 次引用)\n" % [key, _extracted_strings[key]["sources"].size()]
	
	print("\n" + report)
	_update_status("报告已生成（见输出面板）")


func _count_unique_sources() -> int:
	var unique_paths: Dictionary = {}
	for key in _extracted_strings:
		for source in _extracted_strings[key]["sources"]:
			unique_paths[source["path"]] = true
	return unique_paths.size()


# ============================================================
# UI 更新
# ============================================================

func _update_string_list() -> void:
	if not _bottom_panel:
		return
	
	var list := _bottom_panel.get_node_or_null("ScrollContainer/StringList") as ItemList
	if not list:
		return
	
	list.clear()
	for key in _extracted_strings:
		list.add_item(key)


func _update_status(text: String) -> void:
	if _bottom_panel and _bottom_panel.has_node("StatusLabel"):
		_bottom_panel.get_node("StatusLabel").text = text
