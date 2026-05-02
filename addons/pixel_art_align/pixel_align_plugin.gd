@tool
extends EditorPlugin

## 像素艺术对齐工具 - Pixel Art Align Tool
## 强制 Node2D 位置对齐到像素网格，防止亚像素渲染导致的模糊/撕裂问题

# --- 信号 ---
signal pixel_size_changed(new_size: int)
signal snap_mode_changed(mode: String)

# --- 枚举 ---
enum SnapMode {
	POSITION_ONLY,     ## 仅对齐位置
	POSITION_AND_SIZE, ## 对齐位置和尺寸
	ALL_TRANSFORM      ## 对齐所有变换（含旋转缩放）
}

# --- 配置 ---
var _pixel_size: int = 1:  ## 对齐的像素单位（例如低分辨率游戏设为 2 或 4）
	set(value):
		_pixel_size = maxi(1, value)
		pixel_size_changed.emit(_pixel_size)
		_save_settings()

var _snap_mode: SnapMode = SnapMode.POSITION_ONLY:
	set(value):
		_snap_mode = value
		snap_mode_changed.emit(SnapMode.keys()[value])
		_save_settings()

var _enabled: bool = true:
	set(value):
		_enabled = value
		_save_settings()

# --- UI ---
var _toolbar_button: Button
var _bottom_panel: Control

# --- 内部状态 ---
var _editor_interface: EditorInterface
var _undo_redo: EditorUndoRedoManager
var _is_dragging: bool = false
var _drag_start_positions: Dictionary = {}  ## { node_path: Vector2 }


func _enter_tree() -> void:
	_editor_interface = get_editor_interface()
	_undo_redo = _editor_interface.get_undo_redo()
	
	# 加载保存的设置
	_load_settings()
	
	# 创建工具栏按钮
	_create_toolbar_button()
	
	# 创建底部面板
	_create_bottom_panel()
	
	# 连接编辑器信号
	_editor_interface.get_selection().selection_changed.connect(_on_selection_changed)
	scene_changed.connect(_on_scene_changed)
	
	print("[PixelAlign] 插件已加载 - 像素大小: %d, 模式: %s" % [_pixel_size, SnapMode.keys()[_snap_mode]])


func _exit_tree() -> void:
	# 清理
	if _toolbar_button:
		remove_tool_from_menu("Project", _toolbar_button)
		_toolbar_button.queue_free()
	
	if _bottom_panel:
		remove_control_from_bottom_panel(_bottom_panel)
		_bottom_panel.queue_free()
	
	if _editor_interface:
		_editor_interface.get_selection().selection_changed.disconnect(_on_selection_changed)
	
	print("[PixelAlign] 插件已卸载")


# ============================================================
# 工具栏 & 面板
# ============================================================

func _create_toolbar_button() -> void:
	_toolbar_button = Button.new()
	_toolbar_button.text = "像素对齐"
	_toolbar_button.tooltip_text = "像素艺术对齐工具 - 启用/禁用"
	_toolbar_button.toggle_mode = true
	_toolbar_button.button_pressed = _enabled
	_toolbar_button.toggled.connect(_on_toolbar_toggled)
	
	# 放入项目菜单
	add_tool_menu_item("像素对齐设置", _show_settings)


func _create_bottom_panel() -> void:
	_bottom_panel = VBoxContainer.new()
	_bottom_panel.name = "PixelAlignSettings"
	
	# 像素大小设置
	var size_hbox := HBoxContainer.new()
	var size_label := Label.new()
	size_label.text = "像素大小: "
	size_label.custom_minimum_size.x = 80
	var size_spin := SpinBox.new()
	size_spin.name = "PixelSizeSpin"
	size_spin.min_value = 1
	size_spin.max_value = 64
	size_spin.step = 1
	size_spin.value = _pixel_size
	size_spin.value_changed.connect(func(val): _pixel_size = int(val))
	size_spin.tooltip_text = "每个网格单元的像素数"
	
	size_hbox.add_child(size_label)
	size_hbox.add_child(size_spin)
	_bottom_panel.add_child(size_hbox)
	
	# 对齐模式
	var mode_hbox := HBoxContainer.new()
	var mode_label := Label.new()
	mode_label.text = "对齐模式: "
	mode_label.custom_minimum_size.x = 80
	var mode_option := OptionButton.new()
	mode_option.name = "SnapModeOption"
	for mode_name in SnapMode.keys():
		mode_option.add_item(mode_name)
	mode_option.selected = _snap_mode
	mode_option.item_selected.connect(func(idx): _snap_mode = idx as SnapMode)
	mode_option.tooltip_text = "选择需要对齐的属性"
	
	mode_hbox.add_child(mode_label)
	mode_hbox.add_child(mode_option)
	_bottom_panel.add_child(mode_hbox)
	
	# 当前选中信息
	var info_label := Label.new()
	info_label.name = "InfoLabel"
	info_label.text = "选中 0 个节点"
	_bottom_panel.add_child(info_label)
	
	# 批量对齐按钮
	var align_btn := Button.new()
	align_btn.text = "批量对齐选中节点"
	align_btn.tooltip_text = "将当前选中的所有 Node2D 节点对齐到像素网格"
	align_btn.pressed.connect(_batch_align_selected)
	_bottom_panel.add_child(align_btn)
	
	# 全场景对齐按钮
	var scene_btn := Button.new()
	scene_btn.text = "全场景对齐"
	scene_btn.tooltip_text = "对齐当前场景中所有 Node2D 节点（谨慎使用）"
	scene_btn.pressed.connect(_align_all_in_scene)
	_bottom_panel.add_child(scene_btn)
	
	add_control_to_bottom_panel(_bottom_panel, "像素对齐")


# ============================================================
# 核心对齐逻辑
# ============================================================

## 将值对齐到像素网格
func snap_value(value: float, pixel_size: int) -> float:
	if pixel_size <= 1:
		return round(value)
	return floor(value / pixel_size) * pixel_size


## 将 Vector2 对齐到像素网格
func snap_vector2(vec: Vector2, pixel_size: int) -> Vector2:
	return Vector2(snap_value(vec.x, pixel_size), snap_value(vec.y, pixel_size))


## 将 Vector2i 对齐到像素网格
func snap_vector2i(vec: Vector2i, pixel_size: int) -> Vector2i:
	return Vector2i(int(snap_value(float(vec.x), pixel_size)), int(snap_value(float(vec.y), pixel_size)))


## 对齐单个节点
func align_node(node: Node, pixel_size: int, mode: SnapMode) -> bool:
	if not _enabled:
		return false
	
	var modified := false
	
	# Node2D 对齐
	if node is Node2D:
		var n2d := node as Node2D
		
		# 位置对齐
		if mode in [SnapMode.POSITION_ONLY, SnapMode.POSITION_AND_SIZE, SnapMode.ALL_TRANSFORM]:
			var new_pos := snap_vector2(n2d.position, pixel_size)
			if not n2d.position.is_equal_approx(new_pos):
				n2d.position = new_pos
				modified = true
	
	# Control 节点对齐
	elif node is Control:
		var ctrl := node as Control
		
		if mode in [SnapMode.POSITION_ONLY, SnapMode.POSITION_AND_SIZE]:
			var new_pos := snap_vector2(ctrl.position, pixel_size)
			if not ctrl.position.is_equal_approx(new_pos):
				ctrl.position = new_pos
				modified = true
		
		if mode in [SnapMode.POSITION_AND_SIZE, SnapMode.ALL_TRANSFORM]:
			var new_size := snap_vector2(ctrl.size, pixel_size)
			if not ctrl.size.is_equal_approx(new_size):
				ctrl.size = new_size
				modified = true
	
	# Sprite2D 额外检查
	if node is Sprite2D and mode == SnapMode.ALL_TRANSFORM:
		var sprite := node as Sprite2D
		var new_offset := snap_vector2(sprite.offset, pixel_size)
		if not sprite.offset.is_equal_approx(new_offset):
			sprite.offset = new_offset
			modified = true
	
	return modified


## 批量对齐选中的节点
func _batch_align_selected() -> void:
	var selected := _editor_interface.get_selection().get_selected_nodes()
	if selected.is_empty():
		_update_info("没有选中任何节点")
		return
	
	var count := 0
	_undo_redo.create_action("批量像素对齐")
	
	for node in selected:
		if align_node(node, _pixel_size, _snap_mode):
			_undo_redo.add_do_property(node, "position", node.position)
			count += 1
	
	_undo_redo.commit_action()
	_update_info("已对齐 %d 个节点" % count)
	print("[PixelAlign] 批量对齐完成: %d/%d 个节点" % [count, selected.size()])


## 对齐场景中所有 Node2D
func _align_all_in_scene() -> void:
	var scene_root := _editor_interface.get_current_scene()
	if not scene_root:
		_update_info("没有打开的场景")
		return
	
	var all_nodes := _collect_all_nodes(scene_root)
	var count := 0
	
	_undo_redo.create_action("全场景像素对齐")
	
	for node in all_nodes:
		if align_node(node, _pixel_size, _snap_mode):
			_undo_redo.add_do_property(node, "position", node.position)
			count += 1
	
	_undo_redo.commit_action()
	_update_info("场景对齐完成: %d 个节点" % count)
	print("[PixelAlign] 全场景对齐完成: %d 个节点" % count)


## 收集场景中所有节点（递归）
func _collect_all_nodes(root: Node) -> Array[Node]:
	var result: Array[Node] = []
	_collect_nodes_recursive(root, result)
	return result


func _collect_nodes_recursive(node: Node, result: Array[Node]) -> void:
	result.append(node)
	for child in node.get_children():
		_collect_nodes_recursive(child, result)


# ============================================================
# 2D 视口交互拦截
# ============================================================

func _forward_canvas_gui_input(event: InputEvent) -> bool:
	if not _enabled:
		return false
	
	var selected := _editor_interface.get_selection().get_selected_nodes()
	if selected.is_empty():
		return false
	
	# 拖拽结束时对齐
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed and _is_dragging:
			_is_dragging = false
			_snap_selected_nodes(selected)
			return false
		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			# 记录拖拽起始位置
			_drag_start_positions.clear()
			for node in selected:
				if node is Node2D:
					_drag_start_positions[node.get_path()] = (node as Node2D).position
	
	elif event is InputEventMouseMotion:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_is_dragging = true
			# 实时对齐（可选行为）
			# _snap_selected_nodes(selected)
	
	return false


## 拖拽后对齐选中节点
func _snap_selected_nodes(selected: Array[Node]) -> void:
	var count := 0
	
	for node in selected:
		if align_node(node, _pixel_size, _snap_mode):
			count += 1
	
	if count > 0:
		_update_info("自动对齐 %d 个节点" % count)


# ============================================================
# 场景保存时自动对齐
# ============================================================

func _on_scene_changed(scene_root: Node) -> void:
	if not _enabled:
		return
	if not scene_root:
		return
	
	# 可选：场景打开时检查未对齐节点
	var misaligned := _count_misaligned(scene_root)
	if misaligned > 0:
		_update_info("检测到 %d 个未对齐节点" % misaligned)


func _count_misaligned(root: Node) -> int:
	var count := 0
	var all_nodes := _collect_all_nodes(root)
	
	for node in all_nodes:
		if node is Node2D:
			var n2d := node as Node2D
			var snapped := snap_vector2(n2d.position, _pixel_size)
			if not n2d.position.is_equal_approx(snapped):
				count += 1
	
	return count


# ============================================================
# 信号回调
# ============================================================

func _on_selection_changed() -> void:
	var selected := _editor_interface.get_selection().get_selected_nodes()
	_update_info("选中 %d 个节点" % selected.size())


func _on_toolbar_toggled(pressed: bool) -> void:
	_enabled = pressed
	_update_info("像素对齐: %s" % ("开启" if _enabled else "关闭"))


func _show_settings() -> void:
	# 让底部面板可见
	if _bottom_panel:
		make_bottom_panel_item_visible(_bottom_panel)


# ============================================================
# UI 辅助
# ============================================================

func _update_info(text: String) -> void:
	if _bottom_panel and _bottom_panel.has_node("InfoLabel"):
		_bottom_panel.get_node("InfoLabel").text = text


# ============================================================
# 设置持久化
# ============================================================

const SETTINGS_PATH := "user://pixel_align_settings.cfg"

func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("general", "pixel_size", _pixel_size)
	config.set_value("general", "snap_mode", _snap_mode)
	config.set_value("general", "enabled", _enabled)
	config.save(SETTINGS_PATH)


func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		_pixel_size = config.get_value("general", "pixel_size", 1)
		_snap_mode = config.get_value("general", "snap_mode", SnapMode.POSITION_ONLY)
		_enabled = config.get_value("general", "enabled", true)
