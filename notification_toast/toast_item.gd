## ToastItem - 单个吐司项场景脚本
## 支持自定义动画和样式
extends PanelContainer

@onready var icon_label: Label = $HBoxContainer/IconLabel
@onready var message_label: Label = $HBoxContainer/MessageLabel

var _config: Dictionary
var _duration: float = 3.0


func setup(config: Dictionary) -> void:
	_config = config
	_duration = config.get("duration", 3.0)
	
	# 设置背景颜色
	var style := get_theme_stylebox("panel") as StyleBoxFlat
	if style and config.has("bg_color"):
		style.bg_color = config.bg_color
	
	# 设置图标
	if icon_label and config.get("icon", "") != "":
		icon_label.text = config.icon
		icon_label.visible = true
	else:
		if icon_label:
			icon_label.visible = false
	
	# 设置文本
	if message_label:
		message_label.text = config.get("message", "")
		message_label.add_theme_color_override("font_color", 
			config.get("text_color", Color.WHITE))


func _ready() -> void:
	custom_minimum_size = Vector2(300, 50)
	
	# 默认样式
	var style := StyleBoxFlat.new()
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.content_margin_left = 15
	style.content_margin_right = 15
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	style.bg_color = Color("#333333")
	add_theme_stylebox_override("panel", style)


func play_enter_animation() -> void:
	modulate.a = 0.0
	scale = Vector2(0.8, 0.8)
	
	var tween := create_tween()
	tween.set_parallel(true)
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_BACK)
	tween.tween_property(self, "modulate:a", 1.0, 0.3)
	tween.tween_property(self, "scale", Vector2.ONE, 0.3)


func play_exit_animation() -> void:
	var tween := create_tween()
	tween.set_parallel(true)
	tween.set_ease(Tween.EASE_IN)
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	tween.tween_property(self, "scale", Vector2(0.8, 0.8), 0.2)
	tween.tween_callback(queue_free)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		# 点击关闭
		play_exit_animation()
