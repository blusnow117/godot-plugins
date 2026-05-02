## ToastManager - 游戏内通知吐司管理器单例
## 用法: Toast.show("消息内容", "success"), Toast.info("提示")
extends Node

signal toast_shown(message: String, type: String)
signal toast_hidden(message: String)
signal queue_changed(count: int)

## 预设样式类型
enum ToastType {
	INFO,       # 信息 - 蓝色
	SUCCESS,    # 成功 - 绿色
	WARNING,    # 警告 - 橙色
	ERROR,      # 错误 - 红色
	ACHIEVEMENT,# 成就 - 金色
	CUSTOM      # 自定义颜色
}

## 样式预设
const PRESETS := {
	ToastType.INFO: {
		"bg_color": Color("#3498db"),
		"text_color": Color.WHITE,
		"icon": "ℹ",
		"duration": 3.0,
		"sound": ""
	},
	ToastType.SUCCESS: {
		"bg_color": Color("#2ecc71"),
		"text_color": Color.WHITE,
		"icon": "✓",
		"duration": 3.0,
		"sound": ""
	},
	ToastType.WARNING: {
		"bg_color": Color("#f39c12"),
		"text_color": Color.WHITE,
		"icon": "⚠",
		"duration": 4.0,
		"sound": ""
	},
	ToastType.ERROR: {
		"bg_color": Color("#e74c3c"),
		"text_color": Color.WHITE,
		"icon": "✗",
		"duration": 5.0,
		"sound": ""
	},
	ToastType.ACHIEVEMENT: {
		"bg_color": Color("#9b59b6"),
		"text_color": Color("#f1c40f"),
		"icon": "🏆",
		"duration": 4.0,
		"sound": ""
	}
}

## 配置
@export var max_visible: int = 3
@export var default_duration: float = 3.0
@export var animation_duration: float = 0.3
@export var vertical_spacing: float = 10.0
@export var anchor: Vector2 = Vector2(0.5, 0.0)  # 屏幕顶部居中
@export var margin: Vector2 = Vector2(20, 20)

## 吐司队列
var _queue: Array[Dictionary] = []
var _active_toasts: Array[Control] = []
var _toast_scene: PackedScene
var _container: CanvasLayer

## 统计
var _total_shown: int = 0
var _total_hidden: int = 0


func _ready() -> void:
	# 加载吐司场景
	var scene_path := "res://addons/notification_toast/toast_item.tscn"
	if ResourceLoader.exists(scene_path):
		_toast_scene = load(scene_path)
	
	# 创建容器
	_container = CanvasLayer.new()
	_container.layer = 100  # 确保在最上层
	_container.name = "ToastContainer"
	
	var viewport_control := Control.new()
	viewport_control.name = "ViewportControl"
	viewport_control.set_anchors_preset(Control.PRESET_FULL_RECT)
	viewport_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	_container.add_child(viewport_control)
	add_child(_container)


## ============================================
## 公共 API
## ============================================

## 显示信息提示
func info(message: String, duration: float = -1.0) -> void:
	show(message, ToastType.INFO, duration)


## 显示成功提示
func success(message: String, duration: float = -1.0) -> void:
	show(message, ToastType.SUCCESS, duration)


## 显示警告提示
func warning(message: String, duration: float = -1.0) -> void:
	show(message, ToastType.WARNING, duration)


## 显示错误提示
func error(message: String, duration: float = -1.0) -> void:
	show(message, ToastType.ERROR, duration)


## 显示成就提示
func achievement(message: String, duration: float = -1.0) -> void:
	show(message, ToastType.ACHIEVEMENT, duration)


## 核心显示方法
func show(message: String, type: Variant = ToastType.INFO, duration: float = -1.0) -> void:
	var config: Dictionary
	
	if type is String:
		# 支持字符串类型
		match type.to_lower():
			"info", "information": config = PRESETS[ToastType.INFO].duplicate()
			"success", "ok": config = PRESETS[ToastType.SUCCESS].duplicate()
			"warning", "warn": config = PRESETS[ToastType.WARNING].duplicate()
			"error", "fail": config = PRESETS[ToastType.ERROR].duplicate()
			"achievement", "trophy": config = PRESETS[ToastType.ACHIEVEMENT].duplicate()
			_: config = PRESETS[ToastType.INFO].duplicate()
	elif type is int:
		config = PRESETS.get(type, PRESETS[ToastType.INFO]).duplicate()
	else:
		config = PRESETS[ToastType.INFO].duplicate()
	
	config.message = message
	if duration > 0:
		config.duration = duration
	elif duration < 0:
		config.duration = default_duration
	
	_queue.append(config)
	queue_changed.emit(_queue.size())
	_process_queue()
	toast_shown.emit(message, str(type))


## 自定义样式显示
func show_custom(message: String, bg_color: Color, text_color: Color = Color.WHITE, 
		icon: String = "", duration: float = -1.0) -> void:
	var config := {
		"message": message,
		"bg_color": bg_color,
		"text_color": text_color,
		"icon": icon,
		"duration": duration if duration > 0 else default_duration
	}
	_queue.append(config)
	queue_changed.emit(_queue.size())
	_process_queue()
	toast_shown.emit(message, "custom")


## 立即显示（跳过队列）
func show_now(message: String, type: int = ToastType.INFO) -> void:
	# 清空队列
	_queue.clear()
	# 移除所有活动吐司
	for toast in _active_toasts.duplicate():
		_remove_toast(toast)
	
	show(message, type)


## 清除所有吐司
func clear_all() -> void:
	_queue.clear()
	for toast in _active_toasts.duplicate():
		_remove_toast(toast)
	queue_changed.emit(0)


## 获取队列长度
func get_queue_count() -> int:
	return _queue.size()


## 获取活动吐司数量
func get_active_count() -> int:
	return _active_toasts.size()


## ============================================
## 内部方法
## ============================================

func _process_queue() -> void:
	if _queue.is_empty():
		return
	if _active_toasts.size() >= max_visible:
		return
	
	var config := _queue.pop_front()
	queue_changed.emit(_queue.size())
	
	_create_toast(config)


func _create_toast(config: Dictionary) -> void:
	var toast: Control
	
	if _toast_scene:
		toast = _toast_scene.instantiate() as Control
	else:
		toast = _create_default_toast(config)
	
	if not toast:
		push_error("ToastManager: 无法创建吐司")
		return
	
	# 配置吐司
	if toast.has_method("setup"):
		toast.setup(config)
	else:
		_configure_toast_manually(toast, config)
	
	# 添加到容器
	var viewport_control := _container.get_child(0)
	viewport_control.add_child(toast)
	
	# 设置位置
	toast.position = Vector2(margin.x, -toast.size.y)
	
	_active_toasts.append(toast)
	_total_shown += 1
	
	# 入场动画
	_animate_in(toast)
	
	# 延迟隐藏
	get_tree().create_timer(config.duration).timeout.connect(
		func(): _remove_toast(toast)
	)


func _create_default_toast(config: Dictionary) -> Control:
	var panel := PanelContainer.new()
	panel.name = "ToastItem"
	panel.custom_minimum_size = Vector2(300, 50)
	
	# 样式
	var style := StyleBoxFlat.new()
	style.bg_color = config.get("bg_color", Color("#333333"))
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.content_margin_left = 15
	style.content_margin_right = 15
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", style)
	
	# 内容容器
	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(hbox)
	
	# 图标
	if config.get("icon", "") != "":
		var icon_label := Label.new()
		icon_label.text = config.icon
		icon_label.add_theme_font_size_override("font_size", 20)
		hbox.add_child(icon_label)
	
	# 文本
	var label := Label.new()
	label.text = config.get("message", "")
	label.add_theme_color_override("font_color", config.get("text_color", Color.WHITE))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hbox.add_child(label)
	
	return panel


func _configure_toast_manually(toast: Control, config: Dictionary) -> void:
	# 尝试查找并配置子节点
	for child in toast.get_children():
		if child is Label:
			child.text = config.get("message", "")


func _animate_in(toast: Control) -> void:
	var target_y := _get_toast_y(_active_toasts.find(toast))
	var tween := create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_BACK)
	tween.tween_property(toast, "position:y", target_y, animation_duration).from(-toast.size.y - 50)
	
	# 调整其他吐司位置
	_reposition_all_toasts()


func _remove_toast(toast: Control) -> void:
	if not toast or not is_instance_valid(toast):
		return
	
	_active_toasts.erase(toast)
	_total_hidden += 1
	
	# 出场动画
	var tween := create_tween()
	tween.set_ease(Tween.EASE_IN)
	tween.tween_property(toast, "position:y", -toast.size.y - 50, animation_duration * 0.5)
	tween.parallel().tween_property(toast, "modulate:a", 0.0, animation_duration * 0.5)
	tween.tween_callback(toast.queue_free)
	tween.tween_callback(_on_toast_removed)
	
	toast_hidden.emit(toast.name)


func _on_toast_removed() -> void:
	_reposition_all_toasts()
	_process_queue()


func _reposition_all_toasts() -> void:
	for i in _active_toasts.size():
		var toast := _active_toasts[i]
		var target_y := _get_toast_y(i)
		
		if toast.position.y != target_y:
			var tween := create_tween()
			tween.set_ease(Tween.EASE_OUT)
			tween.tween_property(toast, "position:y", target_y, 0.2)


func _get_toast_y(index: int) -> float:
	var y := margin.y
	for i in index:
		if i < _active_toasts.size():
			y += _active_toasts[i].size.y + vertical_spacing
	return y


## 统计方法
func get_stats() -> Dictionary:
	return {
		"total_shown": _total_shown,
		"total_hidden": _total_hidden,
		"active_count": _active_toasts.size(),
		"queue_count": _queue.size()
	}
