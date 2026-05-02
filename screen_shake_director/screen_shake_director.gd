@tool
extends EditorPlugin
## Screen Shake Director - 电影级屏幕震动系统
## 自动加载单例，提供多种震动预设和便捷API

const AUTOLOAD_NAME := "ScreenShake"


func _enter_tree() -> void:
	# 添加自动加载单例
	if not has_autoload(AUTOLOAD_NAME):
		add_autoload_singleton(AUTOLOAD_NAME, "res://addons/screen_shake_director/screen_shake.gd")
	
	# 添加自定义类型到节点菜单
	add_custom_type("ShakeEmitter", "Node", 
		preload("res://addons/screen_shake_director/shake_emitter.gd"), 
		preload("res://addons/screen_shake_director/icon.svg"))


func _exit_tree() -> void:
	remove_custom_type("ShakeEmitter")
	
	if has_autoload(AUTOLOAD_NAME):
		remove_autoload_singleton(AUTOLOAD_NAME)


func has_autoload(name: String) -> bool:
	for autoload in ProjectSettings.get_setting("application/config/autoload", {}):
		if autoload == name:
			return true
	return false
