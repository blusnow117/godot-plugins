@tool
extends EditorPlugin

## 资源健康检查器 - Resource Health Checker
## 扫描项目资源，检测未引用文件、重复资源、过大文件，生成优化报告

const REPORT_PATH := "user://resource_health_report.md"

var _editor_interface: EditorInterface
var _bottom_panel: Control
var _scan_results: Dictionary = {}


func _enter_tree() -> void:
	_editor_interface = get_editor_interface()
	_create_bottom_panel()
	add_tool_menu_item("资源检查: 扫描项目", _scan_project)
	add_tool_menu_item("资源检查: 导出报告", _export_report)
	print("[ResourceCheck] 插件已加载")


func _exit_tree() -> void:
	if _bottom_panel:
		remove_control_from_bottom_panel(_bottom_panel)
		_bottom_panel.queue_free()
	remove_tool_menu_item("资源检查: 扫描项目")
	remove_tool_menu_item("资源检查: 导出报告")


func _create_bottom_panel() -> void:
	_bottom_panel = VBoxContainer.new()
	_bottom_panel.custom_minimum_size.y = 300
	
	var header := Label.new()
	header.text = "📦 资源健康检查器"
	header.add_theme_font_size_override("font_size", 18)
	_bottom_panel.add_child(header)
	
	var btn_bar := HBoxContainer.new()
	var scan_btn := Button.new()
	scan_btn.text = "🔍 扫描"
	scan_btn.pressed.connect(_scan_project)
	btn_bar.add_child(scan_btn)
	
	var report_btn := Button.new()
	report_btn.text = "📄 报告"
	report_btn.pressed.connect(_export_report)
	btn_bar.add_child(report_btn)
	
	_bottom_panel.add_child(btn_bar)
	
	var tree := Tree.new()
	tree.name = "ResultsTree"
	tree.columns = 3
	tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_bottom_panel.add_child(tree)
	
	var status := Label.new()
	status.name = "StatusLabel"
	status.text = "就绪"
	_bottom_panel.add_child(status)
	
	add_control_to_bottom_panel(_bottom_panel, "资源检查")


func _scan_project() -> void:
	_update_status("正在扫描...")
	_scan_results.clear()
	
	# 收集所有资源
	var all_resources := _collect_all_resources()
	var referenced := _collect_referenced_resources()
	
	# 未引用资源
	_scan_results["unused"] = []
	for res_path in all_resources:
		if not res_path in referenced:
			_scan_results["unused"].append(res_path)
	
	# 大文件 (>1MB)
	_scan_results["large_files"] = []
	for res_path in all_resources:
		var size := _get_file_size(res_path)
		if size > 1048576:  # 1MB
			_scan_results["large_files"].append({
				"path": res_path,
				"size_mb": size / 1048576.0
			})
	
	# 重复资源（简单检测：文件名相同）
	_scan_results["duplicates"] = _find_duplicates(all_resources)
	
	_update_tree()
	_update_status("扫描完成 - 未引用: %d, 大文件: %d, 可能重复: %d" % [
		_scan_results["unused"].size(),
		_scan_results["large_files"].size(),
		_scan_results["duplicates"].size()
	])


func _collect_all_resources() -> Array:
	var result: Array = []
	var extensions := ["png", "jpg", "wav", "ogg", "gd", "tscn", "tres", "glb", "gltf"]
	
	var dir := DirAccess.open("res://")
	if not dir:
		return result
	
	_recursive_collect(dir, "res://", extensions, result)
	return result


func _recursive_collect(dir: DirAccess, path: String, extensions: Array, result: Array) -> void:
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		var full_path := path.path_join(file_name)
		if dir.current_is_dir():
			if not file_name.begins_with(".") and file_name != "addons":
				var sub_dir := DirAccess.open(full_path)
				if sub_dir:
					_recursive_collect(sub_dir, full_path, extensions, result)
		else:
			var ext := file_name.get_extension()
			if ext in extensions:
				result.append(full_path)
		file_name = dir.get_next()


func _collect_referenced_resources() -> Array:
	var result: Array = []
	
	# 扫描所有场景和脚本的引用
	var scenes := _collect_all_resources().filter(func(p): return p.ends_with(".tscn"))
	for scene_path in scenes:
		var refs := _extract_references_from_scene(scene_path)
		result.append_array(refs)
	
	return result


func _extract_references_from_scene(path: String) -> Array:
	var refs: Array = []
	var file := FileAccess.open(path, FileAccess.READ)
	if not file:
		return refs
	
	var content := file.get_as_text()
	var regex := RegEx.new()
	regex.compile(r'res://[^\s"]+\.[a-z]+')
	
	for match in regex.search_all(content):
		refs.append(match.get_string())
	
	return refs


func _get_file_size(path: String) -> int:
	# Godot 资源路径转换
	var global_path := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		var file := FileAccess.open(path, FileAccess.READ)
		if file:
			return file.get_length()
	return 0


func _find_duplicates(all_resources: Array) -> Array:
	var name_map: Dictionary = {}
	var duplicates: Array = []
	
	for res_path in all_resources:
		var file_name := res_path.get_file()
		if name_map.has(file_name):
			duplicates.append({
				"name": file_name,
				"paths": [name_map[file_name], res_path]
			})
		else:
			name_map[file_name] = res_path
	
	return duplicates


func _update_tree() -> void:
	if not _bottom_panel:
		return
	
	var tree := _bottom_panel.get_node_or_null("ResultsTree") as Tree
	if not tree:
		return
	
	tree.clear()
	var root := tree.create_item()
	root.set_text(0, "类型")
	root.set_text(1, "数量")
	root.set_text(2, "详情")
	
	# 未引用
	if _scan_results.has("unused"):
		var unused_item := tree.create_item(root)
		unused_item.set_text(0, "⚠️ 未引用")
		unused_item.set_text(1, str(_scan_results["unused"].size()))
		for path in _scan_results["unused"]:
			var child := tree.create_item(unused_item)
			child.set_text(2, path)
	
	# 大文件
	if _scan_results.has("large_files"):
		var large_item := tree.create_item(root)
		large_item.set_text(0, "📦 大文件")
		large_item.set_text(1, str(_scan_results["large_files"].size()))
		for file_data in _scan_results["large_files"]:
			var child := tree.create_item(large_item)
			child.set_text(2, "%s (%.2f MB)" % [file_data["path"], file_data["size_mb"]])
	
	# 重复
	if _scan_results.has("duplicates"):
		var dup_item := tree.create_item(root)
		dup_item.set_text(0, "🔁 可能重复")
		dup_item.set_text(1, str(_scan_results["duplicates"].size()))


func _export_report() -> void:
	if _scan_results.is_empty():
		_scan_project()
	
	var report := "# 资源健康检查报告\n\n"
	report += "生成时间: %s\n\n" % Time.get_datetime_string_from_system()
	
	report += "## 未引用资源 (%d)\n\n" % _scan_results["unused"].size()
	for path in _scan_results["unused"]:
		report += "- `%s`\n" % path
	
	report += "\n## 大文件 (>1MB) (%d)\n\n" % _scan_results["large_files"].size()
	for file_data in _scan_results["large_files"]:
		report += "- `%s` (%.2f MB)\n" % [file_data["path"], file_data["size_mb"]]
	
	report += "\n## 可能重复 (%d)\n\n" % _scan_results["duplicates"].size()
	for dup_data in _scan_results["duplicates"]:
		report += "- `%s`:\n" % dup_data["name"]
		for p in dup_data["paths"]:
			report += "  - `%s`\n" % p
	
	FileAccess.open(REPORT_PATH, FileAccess.WRITE).store_string(report)
	_update_status("报告已导出: %s" % REPORT_PATH)
	print("\n" + report)


func _update_status(text: String) -> void:
	if _bottom_panel and _bottom_panel.has_node("StatusLabel"):
		_bottom_panel.get_node("StatusLabel").text = text