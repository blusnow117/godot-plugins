## ScreenShake - 屏幕震动管理器单例
## 用法: ScreenShake.play("explosion") 或 ScreenShake.shake(0.5, 10.0)
extends Node

signal shake_started(preset_name: String)
signal shake_ended

## 震动预设配置
const PRESETS := {
	"explosion": {
		"intensity": 12.0,
		"duration": 0.4,
		"frequency": 40.0,
		"decay": 2.5,
		"rotation": 0.15
	},
	"earthquake": {
		"intensity": 8.0,
		"duration": 1.0,
		"frequency": 20.0,
		"decay": 1.2,
		"rotation": 0.08
	},
	"footstep": {
		"intensity": 3.0,
		"duration": 0.15,
		"frequency": 60.0,
		"decay": 4.0,
		"rotation": 0.02
	},
	"heartbeat": {
		"intensity": 2.0,
		"duration": 0.1,
		"frequency": 80.0,
		"decay": 5.0,
		"rotation": 0.0
	},
	"hit": {
		"intensity": 6.0,
		"duration": 0.12,
		"frequency": 50.0,
		"decay": 6.0,
		"rotation": 0.1
	},
	"ui_error": {
		"intensity": 2.0,
		"duration": 0.08,
		"frequency": 100.0,
		"decay": 8.0,
		"rotation": 0.0
	},
	"dramatic": {
		"intensity": 20.0,
		"duration": 0.8,
		"frequency": 30.0,
		"decay": 2.0,
		"rotation": 0.25
	}
}

var _camera: Camera2D
var _original_offset: Vector2
var _is_shaking: bool = false
var _shake_tween: Tween
var _shake_queue: Array[Dictionary] = []

## 预览模式（编辑器用）
var preview_mode: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	if _shake_queue.is_empty() or _is_shaking:
		return
	
	var next_shake := _shake_queue.pop_front()
	_execute_shake(next_shake)


## 设置目标相机（自动查找或手动指定）
func setup(target_camera: Camera2D = null) -> void:
	if target_camera:
		_camera = target_camera
	else:
		# 自动查找当前活动相机
		_camera = _find_active_camera()
	
	if _camera:
		_original_offset = _camera.offset


func _find_active_camera() -> Camera2D:
	var cameras := get_tree().get_nodes_in_group("cameras")
	if cameras.is_empty():
		# 递归查找
		return _recursive_find_camera(get_tree().current_scene)
	return cameras[0] as Camera2D


func _recursive_find_camera(node: Node) -> Camera2D:
	for child in node.get_children():
		if child is Camera2D and child.enabled:
			return child
		var found := _recursive_find_camera(child)
		if found:
			return found
	return null


## 使用预设震动
func play(preset_name: String, intensity_mult: float = 1.0) -> void:
	if not PRESETS.has(preset_name):
		push_warning("ScreenShake: 未找到预设 '%s'，可用预设: %s" % [preset_name, PRESETS.keys()])
		return
	
	var preset: Dictionary = PRESETS[preset_name].duplicate()
	preset.intensity *= intensity_mult
	_queue_shake(preset, preset_name)


## 自定义震动
func shake(intensity: float, duration: float = 0.3, frequency: float = 30.0, 
		decay: float = 3.0, rotation: float = 0.1) -> void:
	_queue_shake({
		"intensity": intensity,
		"duration": duration,
		"frequency": frequency,
		"decay": decay,
		"rotation": rotation
	})


## 立即震动（跳过队列）
func shake_now(intensity: float, duration: float = 0.3) -> void:
	_shake_queue.clear()
	if _shake_tween:
		_shake_tween.kill()
	if _camera:
		_camera.offset = _original_offset
	_is_shaking = false
	
	shake(intensity, duration)


## 停止所有震动
func stop_all() -> void:
	_shake_queue.clear()
	if _shake_tween:
		_shake_tween.kill()
	if _camera:
		_camera.offset = _original_offset
	_is_shaking = false
	shake_ended.emit()


func _queue_shake(config: Dictionary, preset_name: String = "custom") -> void:
	config._preset_name = preset_name
	_shake_queue.append(config)


func _execute_shake(config: Dictionary) -> void:
	if not _camera:
		setup()
		if not _camera:
			push_warning("ScreenShake: 未找到相机，请先调用 setup()")
			return
	
	_is_shaking = true
	var preset_name: String = config.get("_preset_name", "custom")
	shake_started.emit(preset_name)
	
	var intensity: float = config.intensity
	var duration: float = config.duration
	var frequency: float = config.frequency
	var decay: float = config.decay
	var rot_amount: float = config.rotation
	
	# 创建补间动画
	_shake_tween = create_tween()
	_shake_tween.set_ease(Tween.EASE_OUT)
	
	var shake_count := int(duration * frequency)
	var interval := duration / shake_count
	
	for i in shake_count:
		var progress := float(i) / shake_count
		var current_intensity := intensity * pow(1.0 - progress, decay)
		
		var offset := Vector2(
			randf_range(-current_intensity, current_intensity),
			randf_range(-current_intensity, current_intensity)
		)
		var rot := randf_range(-rot_amount * (1.0 - progress), rot_amount * (1.0 - progress))
		
		_shake_tween.tween_property(_camera, "offset", 
			_original_offset + offset, interval).from(_camera.offset)
		_shake_tween.parallel().tween_property(_camera, "rotation", 
			rot, interval).from(_camera.rotation)
	
	# 恢复原始位置
	_shake_tween.tween_property(_camera, "offset", _original_offset, interval)
	_shake_tween.parallel().tween_property(_camera, "rotation", 0.0, interval)
	
	_shake_tween.tween_callback(_on_shake_complete)


func _on_shake_complete() -> void:
	_is_shaking = false
	shake_ended.emit()


## 获取可用预设列表
func get_presets() -> Array[String]:
	var result: Array[String] = []
	for key in PRESETS.keys():
		result.append(key)
	return result


## 添加自定义预设
func add_preset(name: String, config: Dictionary) -> void:
	PRESETS[name] = config


## 检查是否正在震动
func is_shaking() -> bool:
	return _is_shaking
