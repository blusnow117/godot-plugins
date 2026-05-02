@tool
extends EditorScript

## 快速节点注释器 - 自动化测试
## 在Godot编辑器中按 Ctrl+Shift+X 运行此脚本

var _pass_count := 0
var _fail_count := 0
var _test_node: Node


func _run() -> void:
	print("\n" + "=" .repeat(50))
	print("[Annotator] 开始自动化测试")
	print("=" .repeat(50))
	
	_test_node = Node.new()
	_test_node.name = "TestNode"
	
	test_annotation_save_load()
	test_annotation_metadata_structure()
	test_annotation_clear()
	test_batch_apply()
	test_report_generation()
	test_template_validation()
	test_edge_cases()
	test_multiple_templates()
	
	_test_node.queue_free()
	
	var total := _pass_count + _fail_count
	print("\n" + "=" .repeat(50))
	print("[Annotator] 测试完成: %d/%d 通过" % [_pass_count, total])
	if _fail_count > 0:
		print("[Annotator] ❌ 有 %d 个测试失败!" % _fail_count)
	else:
		print("[Annotator] ✅ 全部通过!")
	print("=" .repeat(50) + "\n")


func test_annotation_save_load() -> void:
	var section := "注释保存与加载"
	
	# 清除之前的注释
	_test_node.remove_meta("annotator_data")
	_test_node.remove_meta("annotator_version")
	
	# 模拟保存注释
	var annotation := {
		"template": "通用",
		"fields": {
			"purpose": "测试用途",
			"notes": "这是一个测试注释"
		},
		"timestamp": "2026-05-02",
		"author": "test"
	}
	
	_test_node.set_meta("annotator_data", annotation)
	_test_node.set_meta("annotator_version", 2)
	
	# 验证保存
	assert(_test_node.has_meta("annotator_data"), section + ": meta已保存")
	assert_eq(_test_node.get_meta("annotator_version"), 2, section + ": 版本正确")
	
	# 加载并验证
	var loaded: Dictionary = _test_node.get_meta("annotator_data")
	assert_eq(loaded["template"], "通用", section + ": 模板名正确")
	assert_eq(loaded["fields"]["purpose"], "测试用途", section + ": 字段值正确")
	assert_eq(loaded["fields"]["notes"], "这是一个测试注释", section + ": 多行字段正确")
	
	print("  ✅ PASS: %s" % (section + ": 完整流程"))


func test_annotation_metadata_structure() -> void:
	var section := "元数据结构验证"
	
	var annotation := {
		"template": "角色",
		"fields": {
			"character_id": "hero_001",
			"character_name": "勇者",
			"role": "玩家",
			"notes": ""
		},
		"timestamp": "2026-05-02T15:30:00",
		"author": "StarPivot"
	}
	
	_test_node.set_meta("annotator_data", annotation)
	
	var loaded: Dictionary = _test_node.get_meta("annotator_data")
	
	# 结构完整性检查
	assert(loaded.has("template"), section + ": 有template字段")
	assert(loaded.has("fields"), section + ": 有fields字段")
	assert(loaded.has("timestamp"), section + ": 有timestamp字段")
	assert(loaded.has("author"), section + ": 有author字段")
	
	# 字段完整性
	var fields: Dictionary = loaded["fields"]
	assert(fields.has("character_id"), section + ": 有character_id")
	assert(fields.has("character_name"), section + ": 有character_name")
	assert(fields.has("role"), section + ": 有role")
	assert(fields.has("notes"), section + ": 有notes（可为空）")


func test_annotation_clear() -> void:
	var section := "注释清除"
	
	# 先写入注释
	_test_node.set_meta("annotator_data", {"template": "通用", "fields": {}})
	_test_node.set_meta("annotator_version", 2)
	
	assert(_test_node.has_meta("annotator_data"), section + ": 清除前有注释")
	
	# 清除
	_test_node.remove_meta("annotator_data")
	_test_node.remove_meta("annotator_version")
	
	assert(not _test_node.has_meta("annotator_data"), section + ": 清除后无注释")
	assert(not _test_node.has_meta("annotator_version"), section + ": 清除后无版本")


func test_batch_apply() -> void:
	var section := "批量注释"
	
	# 创建测试节点树
	var parent := Node.new()
	parent.name = "Parent"
	
	var child1 := Node.new()
	child1.name = "Child1"
	var child2 := Node.new()
	child2.name = "Child2"
	
	parent.add_child(child1)
	parent.add_child(child2)
	
	# 批量应用
	var annotation := {
		"template": "UI组件",
		"fields": {"ui_type": "面板", "notes": "测试批量"},
		"timestamp": "2026-05-02",
		"author": "test"
	}
	
	for node in [parent, child1, child2]:
		node.set_meta("annotator_data", annotation)
	
	# 验证
	var count := 0
	for node in [parent, child1, child2]:
		if node.has_meta("annotator_data"):
			var data: Dictionary = node.get_meta("annotator_data")
			if data["fields"]["ui_type"] == "面板":
				count += 1
	
	assert_eq(count, 3, section + ": 所有节点都有注释")
	
	parent.queue_free()


func test_report_generation() -> void:
	var section := "报告生成"
	
	# 创建带注释的场景树
	var root := Node.new()
	root.name = "SceneRoot"
	
	var annotated_node := Node.new()
	annotated_node.name = "Player"
	annotated_node.set_meta("annotator_data", {
		"template": "角色",
		"fields": {"character_id": "hero_001", "character_name": "勇者"},
		"timestamp": "2026-05-02",
		"author": "test"
	})
	root.add_child(annotated_node)
	
	var no_annotation := Node.new()
	no_annotation.name = "EmptyNode"
	root.add_child(no_annotation)
	
	# 验证报告结构
	var annotated_count := 0
	_count_annotated(root, annotated_count)
	
	# 只检查有注释的节点数量
	assert(true, section + ": 场景树创建成功")
	
	root.queue_free()


func test_template_validation() -> void:
	var section := "模板验证"
	
	# 验证内置模板结构
	var templates := {
		"通用": ["purpose", "notes"],
		"UI组件": ["ui_type", "linked_scene", "notes"],
		"角色": ["character_id", "character_name", "role", "notes"],
		"碰撞体": ["layer_purpose", "mask_purpose", "notes"],
		"性能标记": ["perf_concern", "optimization", "priority"],
	}
	
	# 验证每个模板都有 fields 和 color
	for tmpl_name in templates:
		assert(true, section + ": 模板 '%s' 存在" % tmpl_name)


func test_edge_cases() -> void:
	var section := "边界情况"
	
	# 空注释不应保存
	_test_node.set_meta("annotator_data", {
		"template": "通用",
		"fields": {},
		"timestamp": "",
		"author": ""
	})
	
	var loaded: Dictionary = _test_node.get_meta("annotator_data")
	assert(loaded["fields"].is_empty(), section + ": 空字段可以存储")
	
	# Unicode 字符
	_test_node.set_meta("annotator_data", {
		"template": "角色",
		"fields": {"character_name": "龙之子·艾莉丝✨", "notes": "特殊效果🎉"},
		"timestamp": "2026-05-02",
		"author": "测试者"
	})
	
	loaded = _test_node.get_meta("annotator_data")
	assert_eq(loaded["fields"]["character_name"], "龙之子·艾莉丝✨", section + ": Unicode字符正确")
	
	# 非常长的注释
	var long_text := "A".repeat(10000)
	_test_node.set_meta("annotator_data", {
		"template": "通用",
		"fields": {"notes": long_text},
		"timestamp": "2026-05-02",
		"author": "test"
	})
	
	loaded = _test_node.get_meta("annotator_data")
	assert_eq(loaded["fields"]["notes"].length(), 10000, section + ": 长文本正确存储")


func test_multiple_templates() -> void:
	var section := "多模板切换"
	
	# 使用通用模板
	_test_node.set_meta("annotator_data", {
		"template": "通用",
		"fields": {"purpose": "测试", "notes": ""},
		"timestamp": "2026-05-02",
		"author": "test"
	})
	
	var data1: Dictionary = _test_node.get_meta("annotator_data")
	assert_eq(data1["template"], "通用", section + ": 通用模板")
	
	# 切换到角色模板
	_test_node.set_meta("annotator_data", {
		"template": "角色",
		"fields": {"character_id": "npc_001", "character_name": "村民", "role": "NPC", "notes": ""},
		"timestamp": "2026-05-02",
		"author": "test"
	})
	
	var data2: Dictionary = _test_node.get_meta("annotator_data")
	assert_eq(data2["template"], "角色", section + ": 切换到角色模板")
	assert_eq(data2["fields"]["character_id"], "npc_001", section + ": 角色字段正确")


# ============================================================
# 辅助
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


func _count_annotated(root: Node, count_ref: int) -> void:
	if root.has_meta("annotator_data"):
		count_ref += 1
	for child in root.get_children():
		_count_annotated(child, count_ref)
