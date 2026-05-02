@tool
extends EditorScript

## 像素对齐工具 - 自动化测试
## 在Godot编辑器中按 Ctrl+Shift+X 运行此脚本

const PIXEL_ALIGN := preload("res://addons/pixel_art_align/pixel_align_plugin.gd")

var _pass_count := 0
var _fail_count := 0


func _run() -> void:
	print("\n" + "=" .repeat(50))
	print("[PixelAlign] 开始自动化测试")
	print("=" .repeat(50))
	
	test_snap_value_integer()
	test_snap_value_float()
	test_snap_value_large_pixel()
	test_snap_vector2()
	test_snap_vector2i()
	test_align_node2d()
	test_align_control()
	test_align_sprite2d_offset()
	test_edge_cases()
	test_misaligned_detection()
	
	var total := _pass_count + _fail_count
	print("\n" + "=" .repeat(50))
	print("[PixelAlign] 测试完成: %d/%d 通过" % [_pass_count, total])
	if _fail_count > 0:
		print("[PixelAlign] ❌ 有 %d 个测试失败!" % _fail_count)
	else:
		print("[PixelAlign] ✅ 全部通过!")
	print("=" .repeat(50) + "\n")


# ============================================================
# 测试用例
# ============================================================

func test_snap_value_integer() -> void:
	var section := "snap_value (pixel_size=1)"
	
	# 整数应该不变
	assert_eq(PIXEL_ALIGN.snap_value(5.0, 1), 5.0, section + ": 整数不变")
	assert_eq(PIXEL_ALIGN.snap_value(0.0, 1), 0.0, section + ": 零不变")
	assert_eq(PIXEL_ALIGN.snap_value(-3.0, 1), -3.0, section + ": 负整数不变")
	
	# 小数应该四舍五入
	assert_eq(PIXEL_ALIGN.snap_value(5.4, 1), 5.0, section + ": 5.4 -> 5")
	assert_eq(PIXEL_ALIGN.snap_value(5.6, 1), 6.0, section + ": 5.6 -> 6")
	assert_eq(PIXEL_ALIGN.snap_value(0.5, 1), 0.0, section + ": 0.5 -> 0 (round to even)")


func test_snap_value_float() -> void:
	var section := "snap_value (pixel_size=1) 浮点"
	
	# 常见亚像素值
	assert_eq(PIXEL_ALIGN.snap_value(100.5, 1), 100.0, section + ": 100.5 -> 100")
	assert_eq(PIXEL_ALIGN.snap_value(100.3, 1), 100.0, section + ": 100.3 -> 100")
	assert_eq(PIXEL_ALIGN.snap_value(100.7, 1), 101.0, section + ": 100.7 -> 101")
	assert_eq(PIXEL_ALIGN.snap_value(-0.3, 1), 0.0, section + ": -0.3 -> 0")
	assert_eq(PIXEL_ALIGN.snap_value(-0.7, 1), -1.0, section + ": -0.7 -> -1")


func test_snap_value_large_pixel() -> void:
	var section := "snap_value (large pixel_size)"
	
	# pixel_size=2: 向下取整到偶数
	assert_eq(PIXEL_ALIGN.snap_value(3.0, 2), 2.0, section + ": 3 -> 2 (ps=2)")
	assert_eq(PIXEL_ALIGN.snap_value(4.0, 2), 4.0, section + ": 4 -> 4 (ps=2)")
	assert_eq(PIXEL_ALIGN.snap_value(5.9, 2), 4.0, section + ": 5.9 -> 4 (ps=2)")
	
	# pixel_size=4
	assert_eq(PIXEL_ALIGN.snap_value(6.0, 4), 4.0, section + ": 6 -> 4 (ps=4)")
	assert_eq(PIXEL_ALIGN.snap_value(8.0, 4), 8.0, section + ": 8 -> 8 (ps=4)")
	assert_eq(PIXEL_ALIGN.snap_value(15.0, 4), 12.0, section + ": 15 -> 12 (ps=4)")


func test_snap_vector2() -> void:
	var section := "snap_vector2"
	
	var result := PIXEL_ALIGN.snap_vector2(Vector2(10.5, 20.3), 1)
	assert_eq(result.x, 10.0, section + ": x=10.5 -> 10")
	assert_eq(result.y, 20.0, section + ": y=20.3 -> 20")
	
	result = PIXEL_ALIGN.snap_vector2(Vector2(-1.5, -2.5), 1)
	assert_eq(result.x, -2.0, section + ": x=-1.5 -> -2")
	assert_eq(result.y, -2.0, section + ": y=-2.5 -> -2")
	
	# 大像素
	result = PIXEL_ALIGN.snap_vector2(Vector2(7, 3), 4)
	assert_eq(result.x, 4.0, section + ": x=7 -> 4 (ps=4)")
	assert_eq(result.y, 0.0, section + ": y=3 -> 0 (ps=4)")


func test_snap_vector2i() -> void:
	var section := "snap_vector2i"
	
	var result := PIXEL_ALIGN.snap_vector2i(Vector2i(11, 7), 4)
	assert_eq(result.x, 8, section + ": x=11 -> 8 (ps=4)")
	assert_eq(result.y, 4, section + ": y=7 -> 4 (ps=4)")


func test_align_node2d() -> void:
	var section := "align_node (Node2D)"
	
	# 创建临时节点测试
	var node := Node2D.new()
	node.position = Vector2(10.5, 20.7)
	
	var mode: int = 0  # POSITION_ONLY
	var aligned := PIXEL_ALIGN.align_node(node, 1, mode)
	
	assert(aligned, section + ": 应该检测到需要对齐")
	assert_eq(node.position.x, 10.0, section + ": x 对齐")
	assert_eq(node.position.y, 21.0, section + ": y 对齐")
	
	# 已对齐的节点不应该修改
	node.position = Vector2(10.0, 21.0)
	aligned = PIXEL_ALIGN.align_node(node, 1, mode)
	assert(not aligned, section + ": 已对齐节点不应修改")
	
	node.queue_free()


func test_align_control() -> void:
	var section := "align_node (Control)"
	
	# POSITION_ONLY 模式
	var ctrl := Control.new()
	ctrl.position = Vector2(10.5, 20.3)
	ctrl.size = Vector2(100.5, 200.7)
	
	var aligned := PIXEL_ALIGN.align_node(ctrl, 1, 0)  # POSITION_ONLY
	assert(aligned, section + ": POSITION_ONLY 应对齐位置")
	assert_eq(ctrl.position.x, 10.0, section + ": 位置x对齐")
	# 尺寸不应改变
	assert_eq(ctrl.size.x, 100.5, section + ": POSITION_ONLY 不改尺寸")
	
	# POSITION_AND_SIZE 模式
	ctrl.position = Vector2(10.5, 20.3)
	ctrl.size = Vector2(100.5, 200.7)
	aligned = PIXEL_ALIGN.align_node(ctrl, 1, 1)  # POSITION_AND_SIZE
	assert(aligned, section + ": POSITION_AND_SIZE 应对齐")
	assert_eq(ctrl.size.x, 100.0, section + ": 尺寸x对齐")
	
	ctrl.queue_free()


func test_align_sprite2d_offset() -> void:
	var section := "align_node (Sprite2D offset)"
	
	var sprite := Sprite2D.new()
	sprite.position = Vector2(10.0, 20.0)  # 已对齐
	sprite.offset = Vector2(5.5, 3.7)     # 未对齐
	
	# ALL_TRANSFORM 模式应该对齐 offset
	var aligned := PIXEL_ALIGN.align_node(sprite, 1, 2)  # ALL_TRANSFORM
	assert(aligned, section + ": ALL_TRANSFORM 应对齐 offset")
	assert_eq(sprite.offset.x, 6.0, section + ": offset x 对齐")
	
	sprite.queue_free()


func test_edge_cases() -> void:
	var section := "边界情况"
	
	# pixel_size = 0 (应被钳制为1)
	assert_eq(PIXEL_ALIGN.snap_value(5.5, 0), 6.0, section + ": pixel_size=0 钳制为1")
	
	# 非常大的数
	assert_eq(PIXEL_ALIGN.snap_value(999999.5, 1), 1000000.0, section + ": 大数")
	
	# 非常小的数
	assert_eq(PIXEL_ALIGN.snap_value(0.001, 1), 0.0, section + ": 极小数")
	assert_eq(PIXEL_ALIGN.snap_value(-0.001, 1), 0.0, section + ": 极小负数")
	
	# 非Node2D节点
	var timer := Timer.new()
	var aligned := PIXEL_ALIGN.align_node(timer, 1, 0)
	assert(not aligned, section + ": Timer 不应被对齐")
	timer.queue_free()


func test_misaligned_detection() -> void:
	var section := "未对齐检测"
	
	# 创建测试场景树
	var root := Node2D.new()
	root.name = "Root"
	
	var aligned_node := Node2D.new()
	aligned_node.name = "Aligned"
	aligned_node.position = Vector2(10.0, 20.0)
	root.add_child(aligned_node)
	
	var misaligned_node := Node2D.new()
	misaligned_node.name = "Misaligned"
	misaligned_node.position = Vector2(10.5, 20.0)
	root.add_child(misaligned_node)
	
	# 使用插件的内部方法检查
	var count := 0
	var all_nodes: Array[Node] = [root, aligned_node, misaligned_node]
	for node in all_nodes:
		if node is Node2D:
			var n2d := node as Node2D
			var snapped := PIXEL_ALIGN.snap_vector2(n2d.position, 1)
			if not n2d.position.is_equal_approx(snapped):
				count += 1
	
	assert_eq(count, 1, section + ": 检测到1个未对齐节点")
	
	root.queue_free()


# ============================================================
# 断言辅助
# ============================================================

func assert_eq(actual: Variant, expected: Variant, context: String) -> void:
	if actual == expected:
		_pass_count += 1
		print("  ✅ PASS: %s" % context)
	else:
		_fail_count += 1
		print("  ❌ FAIL: %s (期望: %s, 实际: %s)" % [context, expected, actual])


func assert(condition: bool, context: String) -> void:
	if condition:
		_pass_count += 1
		print("  ✅ PASS: %s" % context)
	else:
		_fail_count += 1
		print("  ❌ FAIL: %s" % context)
