## ShakeEmitter - 震动发射器节点
## 可放置在场景中，触发特定震动事件
@tool
extends Node
class_name ShakeEmitter

## 预设名称
@export var preset: String = "hit":
	set(value):
		preset = value
		_update_preset_info()

## 强度倍数
@export_range(0.1, 3.0) var intensity_mult: float = 1.0

## 触发时机
@export var trigger_on_ready: bool = false
@export var auto_trigger_interval: float = 0.0

## 是否在编辑器中预览
@export var preview_in_editor: bool = false:
	set(value):
		if value and Engine.is_editor_hint():
			trigger()
		preview_in_editor = false

var _timer: Timer
var _preset_info: String = ""


func _ready() -> void:
	if trigger_on_ready:
		trigger()
	
	if auto_trigger_interval > 0.0:
		_timer = Timer.new()
		_timer.wait_time = auto_trigger_interval
		_timer.autostart = true
		_timer.timeout.connect(trigger)
		add_child(_timer)


func trigger() -> void:
	if Engine.is_editor_hint():
		# 编辑器预览
		print("[ShakeEmitter] 触发震动预设: %s" % preset)
	else:
		# 游戏运行时
		if ScreenShake:
			ScreenShake.play(preset, intensity_mult)


func _update_preset_info() -> void:
	if ScreenShake and ScreenShake.PRESETS.has(preset):
		var config = ScreenShake.PRESETS[preset]
		_preset_info = "强度: %.1f, 持续: %.2fs" % [config.intensity, config.duration]
	else:
		_preset_info = "自定义预设"


func _get_configuration_warnings() -> PackedStringArray:
	var warnings: PackedStringArray = []
	
	if not ScreenShake or not ScreenShake.PRESETS.has(preset):
		warnings.append("预设 '%s' 不存在" % preset)
	
	return warnings
