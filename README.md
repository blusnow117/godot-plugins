# 🎮 Godot Creative Plugins / Godot 创新插件合集

> **11 creative and practical Godot 4.x editor plugins to boost your development efficiency!**
> **11款高效实用的 Godot 4.x 编辑器插件，快速提升开发效率！**

[![Godot 4.x](https://img.shields.io/badge/Godot-4.x-blue)]()
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)]()
[![Plugins](https://img.shields.io/badge/Plugins-11-orange)]()

---

## 📦 Plugin List / 插件列表

| # | Plugin 插件 | Description 功能 | Difficulty 难度 |
|---|------------|-----------------|----------------|
| 1 | 🎨 **Pixel Art Align** / 像素艺术对齐工具 | Force node positions to pixel-perfect grid / 强制节点位置对齐像素网格 | ⭐ |
| 2 | 📝 **Quick Annotator** / 快速节点注释器 | Structured annotations with templates / 结构化注释标签+模板 | ⭐⭐ |
| 3 | 📊 **Performance Dashboard** / 性能监控仪表盘 | Real-time FPS, memory, node count monitoring / 实时监控FPS/内存/节点数 | ⭐⭐ |
| 4 | 🌐 **Localization Helper** / 本地化助手 | Extract strings, generate POT/CSV / 提取翻译字符串，生成POT/CSV | ⭐⭐ |
| 5 | 📦 **Resource Health Checker** / 资源健康检查器 | Detect unused/large/duplicate resources / 检测未引用/大文件/重复资源 | ⭐⭐⭐ |
| 6 | 🔗 **Signal Map Generator** / 信号地图生成器 | Analyze signal connections, Mermaid diagrams / 分析信号连接，生成Mermaid图 | ⭐⭐⭐ |
| 7 | 📸 **Scene Snapshot Comparer** / 场景快照对比器 | Save snapshots, compare version diffs / 保存快照对比版本差异 | ⭐⭐⭐⭐ |
| 8 | 🔧 **Batch Scene Processor** / 批量场景处理器 | Batch modify properties across scenes / 批量修改属性/替换资源 | ⭐⭐⭐ |
| 9 | 📳 **Screen Shake Director** / 电影级屏幕震动 | Cinematic camera shake presets, one-line API / 7种震动预设，一键调用 | ⭐⭐ |
| 10 | 💾 **Smart Save Manager** / 智能存档系统 | Multi-slot saves, auto-save, thumbnails / 多槽位存档，自动保存，缩略图 | ⭐⭐ |
| 11 | 🔔 **Notification Toast** / 游戏通知吐司 | In-game toast notifications with queue / 游戏内通知系统，队列管理 | ⭐⭐ |

---

## 🚀 Quick Install / 快速安装

### Method 1: Download ZIP / 方法一：下载ZIP

1. Download ZIP from Releases / 从Releases下载ZIP
2. Extract to your project's `addons/` directory / 解压到项目的 `addons/` 目录
3. Enable in Godot: **Project → Project Settings → Plugins** / 在Godot中启用

### Method 2: Clone Repository / 方法二：克隆仓库

```bash
git clone https://github.com/blusnow117/godot-plugins.git
cp -r godot-plugins/addons/* your_project/addons/
```

---

## 📖 Documentation / 详细文档

Each plugin has its own README / 每个插件都有独立文档：

- [🎨 Pixel Art Align / 像素艺术对齐工具](addons/pixel_art_align/README.md)
- [📝 Quick Annotator / 快速节点注释器](addons/quick_annotator/README.md)
- [📊 Performance Dashboard / 性能监控仪表盘](addons/performance_dashboard/README.md)
- [🌐 Localization Helper / 本地化助手](addons/localization_helper/README.md)
- [📦 Resource Health Checker / 资源健康检查器](addons/resource_health_checker/README.md)
- [🔗 Signal Map Generator / 信号地图生成器](addons/signal_map_generator/README.md)
- [📸 Scene Snapshot Comparer / 场景快照对比器](addons/scene_snapshot_comparer/README.md)
- [🔧 Batch Scene Processor / 批量场景处理器](addons/batch_scene_processor/README.md)
- [📳 Screen Shake Director / 电影级屏幕震动](addons/screen_shake_director/README.md)
- [💾 Smart Save Manager / 智能存档系统](addons/smart_save_manager/README.md)
- [🔔 Notification Toast / 游戏通知吐司](addons/notification_toast/README.md)

---

## ✨ Highlights / 核心特性

### 🎨 Pixel Art Align / 像素艺术对齐
- Auto-snap Node2D positions to pixel grid / 自动对齐到像素网格
- Configurable pixel size (1/2/4/8) / 可配置像素大小
- 3 snap modes: Position / Position+Size / All Transform / 三种对齐模式
- Batch align selected or all nodes / 批量对齐选中或全部节点

### 📝 Quick Annotator / 快速节点注释器
- 5 built-in templates (General, UI, Character, Collision, Performance) / 5种内置模板
- Custom JSON templates supported / 支持自定义JSON模板
- Batch annotate node subtrees / 批量标注子树
- Export Markdown reports / 导出Markdown报告
- Full undo/redo support / 完整撤销支持

### 📊 Performance Dashboard / 性能监控仪表盘
- 11 real-time metrics (FPS, frame time, memory, nodes, draw calls, physics, etc.) / 11项实时指标
- 3-level alerts (OK / Warning / Danger) / 三级告警
- Performance snapshots & comparison / 性能快照对比
- Auto-generated optimization suggestions / 自动优化建议

### 🌐 Localization Helper / 本地化助手
- Auto-extract `tr()` / `tr_n()` / `RTR()` strings / 自动提取翻译字符串
- Generate GNU gettext POT templates / 生成POT模板
- CSV import/export for translator collaboration / CSV导入导出协作翻译
- Multi-language PO generation / 多语言PO文件生成

### 📦 Resource Health Checker / 资源健康检查器
- Detect unused resources / 检测未引用资源
- Find large files (>1MB warning) / 发现大文件
- Detect potential duplicates / 检测潜在重复
- Markdown optimization reports / Markdown优化报告

### 🔗 Signal Map Generator / 信号地图生成器
- Analyze all signal connections in scenes / 分析场景信号连接
- Generate Mermaid flowchart diagrams / 生成Mermaid流程图
- Single scene or full project scan / 单场景或全项目扫描
- One-click copy to clipboard / 一键复制到剪贴板

### 📸 Scene Snapshot Comparer / 场景快照对比器
- Save scene structure snapshots / 保存场景结构快照
- Visual diff: Added / Removed / Modified nodes / 可视化差异对比
- Multiple snapshot management / 多快照管理

### 🔧 Batch Scene Processor / 批量场景处理器
- Batch modify node properties (position, modulate, texture, etc.) / 批量修改属性
- Replace resource references across scenes / 批量替换资源引用
- Pattern matching with wildcards / 通配符匹配
- Preview before execution / 执行前预览

### 📳 Screen Shake Director / 电影级屏幕震动
- 7 cinematic shake presets (explosion, earthquake, footstep, etc.) / 7种电影级震动预设
- One-line API: `ScreenShake.play("explosion")` / 一行代码调用
- Queue system for consecutive shakes / 震动队列，连续不冲突
- ShakeEmitter node for visual setup / ShakeEmitter可视化节点
- Configurable intensity, decay, rotation / 可配置强度、衰减、旋转

### 💾 Smart Save Manager / 智能存档系统
- One-line save/load: `SaveManager.save("slot_1")` / 一行代码存读档
- Multiple save slots with metadata / 多槽位，带元数据
- Auto-save with configurable interval / 可配置自动存档
- Save thumbnails / auto-screenshot / 存档缩略图自动截图
- SaveableObject base class for auto-save / SaveableObject基类
- Optional XOR encryption / 可选XOR加密

### 🔔 Notification Toast / 游戏通知吐司
- 5 preset styles: info, success, warning, error, achievement / 5种预设样式
- Queue management, no overlap / 队列管理，避免重叠
- Smooth enter/exit animations / 流畅入场/出场动画
- Click to dismiss / 点击关闭
- 6 anchor positions (top/bottom, left/center/right) / 6种锚点位置

---

## 🧪 Testing / 测试

Each plugin includes automated test scripts / 每个插件都包含自动化测试：

1. Open `test_xxx.gd` in the Godot editor / 在编辑器中打开测试脚本
2. Press `Ctrl+Shift+X` to run / 按快捷键运行
3. Check the Output panel for results / 查看输出面板结果

---

## 🎯 Recommended Usage / 推荐使用顺序

| Week 周 | Plugins 插件 | Purpose 用途 |
|---------|-------------|-------------|
| 1 | Pixel Align + Annotator / 像素对齐 + 注释器 | Setup workflow / 建立开发流程 |
| 2 | Performance + Localization / 性能监控 + 本地化 | Optimization & i18n / 优化和国际化 |
| 3 | Resource Checker + Signal Map / 资源检查 + 信号地图 | Maintenance & architecture / 维护和架构 |
| 4 | Snapshot + Batch Processor / 快照对比 + 批量处理 | Version control & refactoring / 版本管理和重构 |

---

## 🤝 Contributing / 贡献

Issues and Pull Requests are welcome! / 欢迎提交Issue和PR！

**Roadmap / 开发路线：**
- [ ] Plugin cross-integration (Annotator + Snapshot) / 插件联动
- [ ] Cloud sync for team collaboration / 云端同步
- [ ] AI-powered auto-annotation / AI自动注释
- [ ] Visual performance trend charts / 可视化性能趋势图

---

## 📜 License / 许可证

MIT License - Free for commercial and personal projects. / 自由使用于商业和个人项目。

---

## 📞 Support / 支持

- **Issues**: [GitHub Issues](https://github.com/blusnow117/godot-plugins/issues)
- **Discussions**: [GitHub Discussions](https://github.com/blusnow117/godot-plugins/discussions)

---

**Make Godot development more efficient! / 让 Godot 开发更高效！** 🚀
