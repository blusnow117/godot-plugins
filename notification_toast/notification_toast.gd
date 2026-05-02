@tool
extends EditorPlugin
## Notification Toast - 游戏内通知吐司系统编辑器插件

const AUTOLOAD_NAME := "Toast"
const SCENE_PATH := "res://addons/notification_toast/toast_container.tscn"


func _enter_tree() -> void:
	# 添加自动加载单例
	if not _has_autoload(AUTOLOAD_NAME):
		add_autoload_singleton(AUTOLOAD_NAME, "res://addons/notification_toast/toast_manager.gd")
	
	# 添加自定义类型
	add_custom_type("ToastContainer", "CanvasLayer", 
		preload("res://addons/notification_toast/toast_container.gd"), 
		null)


func _exit_tree() -> void:
	remove_custom_type("ToastContainer")
	
	if _has_autoload(AUTOLOAD_NAME):
		remove_autoload_singleton(AUTOLOAD_NAME)


func _has_autoload(name: String) -> bool:
	for key in ProjectSettings.get_setting("application/config/autoload", {}):
		if key == name:
			return true
	return false
