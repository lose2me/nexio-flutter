# Nexio Flutter

为 NexioSchedule 的 Flutter 移植重写的组件。按使用范围拆成三个独立包。Nexio UI 用 Flutter 团队的 `path_parsing` 解析 SVG 图标，另外两个包仅依赖 Flutter SDK。

- [Nexio UI](packages/nexio_ui) 提供主题、分组设置、图标、导航、菜单、调色板和滚轮选择器。
- [Miuix Flutter](packages/miuix_flutter) 提供开关、滑块、分段控件、回弹和渐进模糊。
- [Soft Glass](packages/soft_glass) 提供柔光玻璃、液态玻璃、清透磨砂和无材质四档效果，支持指尖高光和胶囊融合。

进入任一包目录，运行 `flutter pub get && flutter test`。各包内附来源说明和 Apache-2.0 许可。
