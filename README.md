# 🎮 Godot 创新插件合集

> **8款高效实用的 Godot 4.x 编辑器插件，快速提升开发效率！**

![Godot 4.x](https://img.shields.io/badge/Godot-4.x-blue)
![License](https://img.shields.io/badge/License-MIT-green)
![Plugins](https://img.shields.io/badge/Plugins-8-orange)

---

## 📦 插件列表

| # | 插件名称 | 功能 | 开发难度 | 推荐优先级 |
|---|---------|------|---------|-----------|
| 1 | 🎨 **像素艺术对齐工具** | 强制节点位置对齐像素网格 | ⭐ (1-2天) | 🥇 第一个 |
| 2 | 📝 **快速节点注释器** | 为节点添加结构化注释标签 | ⭐⭐ (2-3天) | 🥈 第二个 |
| 3 | 📊 **性能监控仪表盘** | 实时监控FPS/内存/节点数等 | ⭐⭐ (2-3天) | 🥉 第三个 |
| 4 | 🌐 **本地化助手** | 提取翻译字符串，生成POT/CSV | ⭐⭐ (2-3天) | 第四个 |
| 5 | 📦 **资源健康检查器** | 检测未引用资源/大文件/重复 | ⭐⭐⭐ (3-4天) | 第五个 |
| 6 | 🔗 **信号地图生成器** | 分析信号连接，生成Mermaid图 | ⭐⭐⭐ (3-4天) | 第六个 |
| 7 | 📸 **场景快照对比器** | 保存快照对比版本差异 | ⭐⭐⭐⭐ (4-5天) | 第七个 |
| 8 | 🔧 **批量场景处理器** | 批量修改属性/替换资源 | ⭐⭐⭐ (3-4天) | 第八个 |

---

## 🚀 快速安装

### 方法1：直接下载 ZIP

1. 运行 `package_all.bat` 打包所有插件
2. 或单独下载各插件的 ZIP 文件
3. 解压到项目的 `addons/` 目录
4. 在 Godot 中启用：**项目 → 项目设置 → 插件**

### 方法2：复制整个 addons 目录

```bash
cp -r addons/* your_project/addons/
```

---

## 📖 详细文档

每个插件都有独立的 README 文档：

- [像素艺术对齐工具](addons/pixel_art_align/README.md)
- [快速节点注释器](addons/quick_annotator/README.md)
- [性能监控仪表盘](addons/performance_dashboard/README.md)
- [本地化助手](addons/localization_helper/README.md)
- [资源健康检查器](addons/resource_health_checker/README.md)
- [信号地图生成器](addons/signal_map_generator/README.md)
- [场景快照对比器](addons/scene_snapshot_comparer/README.md)
- [批量场景处理器](addons/batch_scene_processor/README.md)

---

## ✨ 核心特性

### 🎨 像素艺术对齐工具
```gdscript
# 自动将节点位置对齐到像素网格
# 防止亚像素渲染导致的模糊和撕裂
pixel_size = 2  # 低分辨率游戏用2或4
```

### 📝 快速节点注释器
```gdscript
# 为节点添加标准化注释
# 支持多种模板（通用/UI组件/角色/碰撞体/性能标记）
# 导出 Markdown 报告
```

### 📊 性能监控仪表盘
```gdscript
# 实时监控11项关键指标
# FPS/帧时间/内存/节点数/Draw Calls/物理体
# 自动告警和优化建议
```

---

## 🧪 测试

每个插件都包含自动化测试脚本：

1. 在编辑器中打开 `test_xxx.gd`
2. 按 `Ctrl+Shift+X` 运行脚本
3. 查看输出面板的测试结果

---

## 📦 打包发布

### 打包所有插件
```bash
# Windows
package_all.bat

# 或手动打包
cd d:/workbuddy/创意/Godot插件开发
powershell Compress-Archive -Path addons/pixel_art_align -DestinationPath dist/pixel_art_align_v1.0.0.zip
```

### 发布到 GitHub
```bash
git init
git add .
git commit -m "Initial commit: 8 Godot plugins"
git tag v1.0.0
git remote add origin https://github.com/你的用户名/godot-plugins.git
git push -u origin main --tags
```

### 提交到 Godot Asset Library
访问 https://godotengine.org/asset-library/asset

---

## 💰 收益路径

| 插件 | 免费版 | Pro版 | 企业版 | 课程 |
|------|--------|-------|-------|------|
| 像素对齐 | ✅ | - | - | $29 |
| 节点注释器 | ✅ 基础 | $4.99 | $49 | $39 |
| 性能监控 | ✅ 基础 | $7.99 | $99 | - |
| 本地化助手 | ✅ | $6.99 | $99 | $49 |
| 资源检查器 | ✅ 扫描 | $4.99 | $49 | - |
| 信号地图 | ✅ 开源 | - | - | $29 |
| 场景快照 | ✅ 10个 | $9.99 | $99 | - |
| 批量处理器 | ✅ 基础 | $8.99 | $99 | - |

---

## 🎯 推荐使用顺序

### 第1周：像素对齐 + 节点注释器
- 熟悉插件开发流程
- 建立使用习惯

### 第2周：性能监控 + 本地化助手
- 性能优化准备
- 国际化准备

### 第3周：资源检查 + 信号地图
- 项目维护工具
- 架构理解工具

### 第4周：快照对比 + 批量处理
- 版本管理增强
- 批量重构工具

---

## 🤝 贡献

欢迎提交 Issue 和 Pull Request！

开发路线：
- [ ] 插件间联动（注释器 + 快照对比器）
- [ ] 云端同步（团队协作）
- [ ] AI辅助（自动生成注释）
- [ ] 可视化图表（性能趋势图）

---

## 📜 许可证

MIT License - 自由使用于商业和个人项目。

---

## 📞 支持

- GitHub Issues: 技术问题
- Email: 功能定制
- Bilibili/YouTube: 使用教程

---

**让 Godot 开发更高效，让项目维护更简单！** 🚀