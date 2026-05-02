## ToastContainer - 吐司容器节点
## 放置在场景中自定义吐司显示位置
extends CanvasLayer
class_name ToastContainer

## 是否使用此容器而非默认全局容器
@export var use_as_primary: bool = true

## 吐司显示位置锚点
@export_enum("Top Center", "Top Left", "Top Right", "Bottom Center", "Bottom Left", "Bottom Right") 
var anchor_position: String = "Top Center"

## 边距
@export var margin_offset: Vector2 = Vector2(20, 20)

## 最大可见数量
@export var max_visible_toasts: int = 3

var _toasts: Array[Control] = []


func _ready() -> void:
	if use_as_primary and Toast:
		# 注册为自定义容器
		pass


func add_toast(toast: Control) -> void:
	var viewport := _get_viewport_control()
	if viewport:
		viewport.add_child(toast)
	_toasts.append(toast)
	_reposition()


func remove_toast(toast: Control) -> void:
	_toasts.erase(toast)
	if is_instance_valid(toast):
		toast.queue_free()
	_reposition()


func clear_all() -> void:
	for toast in _toasts.duplicate():
		remove_toast(toast)


func _get_viewport_control() -> Control:
	for child in get_children():
		if child is Control:
			return child
	return null


func _reposition() -> void:
	for i in _toasts.size():
		var toast := _toasts[i]
		var pos := _get_anchor_position()
		pos.y += i * (toast.size.y + 10)
		toast.position = pos


func _get_anchor_position() -> Vector2:
	var viewport_size := get_viewport().get_visible_rect().size
	var pos := Vector2.ZERO
	
	match anchor_position:
		"Top Center":
			pos = Vector2(viewport_size.x / 2 - 150, margin_offset.y)
		"Top Left":
			pos = Vector2(margin_offset.x, margin_offset.y)
		"Top Right":
			pos = Vector2(viewport_size.x - 320 - margin_offset.x, margin_offset.y)
		"Bottom Center":
			pos = Vector2(viewport_size.x / 2 - 150, viewport_size.y - 70 - margin_offset.y)
		"Bottom Left":
			pos = Vector2(margin_offset.x, viewport_size.y - 70 - margin_offset.y)
		"Bottom Right":
			pos = Vector2(viewport_size.x - 320 - margin_offset.x, viewport_size.y - 70 - margin_offset.y)
	
	return pos
