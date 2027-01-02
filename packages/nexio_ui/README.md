# Nexio UI

参考 [NexioUI](https://github.com/HaoZai000/NexioUI) 重写的应用常用组件。将 `nexioTheme()` 传给 MaterialApp，使用 `NexioCard` 分组、`NexioTile` 展示设置项。

```yaml
dependencies:
  nexio_ui:
    git:
      url: https://github.com/lose2me/nexio-flutter.git
      path: packages/nexio_ui
      ref: main
```

```dart
import 'package:nexio_ui/nexio_ui.dart';

// build 方法中的用法
return NexioCard(children: [NexioTile("上课时间", detail: "默认作息", onTap: () {})]);
```

`NexioTile` 在普通设置行使用 10 × 16 的箭头，传入 `leading` 时改用 17 的导航图标。两者均跟随文字方向。默认按内容宽度排版，右侧值和箭头合计最多占可用空间的 60%。自定义控件仍可通过 `detailFlex` 指定值与标题的宽度比例。

`NexioPress` 在触摸开始时显示按压反馈，滑动或取消会复位，点击和长按由 Flutter 手势系统判定。开启减少动态效果后保留操作并关闭缩放。

`NexioShortcutBar(items: [NexioShortcut(NexioSymbol.paste, "粘贴", paste)])` 支持横向滑选。松手执行当前项，移出或取消时不执行。用 `NexioShortcutBar.widthFor(n)` 计算浮层宽度。设 `showLabels: true` 可显示带文字的编辑栏。回调传 `null` 会禁用该项，`surfaceBuilder` 可包裹跟随滑动的玻璃背景。

`NexioColorPalette(color: color, onChanged: select)` 支持点按、滑动选色和调节透明度。用 `colorLabel` 和 `opacityLabel` 设置读屏标签。

`NexioInlineNumber(value: height, min: 34, max: 92, label: '卡片高度', onChanged: setHeight)` 可直接编辑滑杆旁的数值，失焦时恢复规范格式。

`NexioTextField(label: "课表名称", inDialog: true, onChanged: onNameChanged)` 在输入后把标签移到框内上方。可传入 `controller` 或 `initialValue`，支持多行、表单校验和减少动态效果。

`NexioCheckbox(value: selected, label: "单周", onTap: toggle)` 支持三态选择。传入 `null` 表示只选中一部分。如果整行已经负责点击与文字，可以把 `NexioCheckMark(value: selected)` 放在行尾。

`NexioSegmentedControl(options: labels, index: index, onSelected: select)` 支持点按、拖动和快甩。它和 `NexioBar` 共用选中块动效，支持双向文字和减少动态效果。固定在页头时，用 `NexioSegmentedControl.heightOf(context)` 预留随字号变化的高度。

`NexioPageIndicator(labels: labels, position: page, onSelected: select)` 接收连续的翻页位置。选中胶囊会随手指在相邻页面间伸缩，支持点按跳转与双向文字。

`NexioFlowBackground(colors: palette, seconds: clock)` 使用六个颜色和四个移动光点绘制背景。传入按秒计时的 `ValueListenable<double>`，页面被遮挡时可暂停同一个时钟。用 `NexioFlowMotion` 调整光点位置、半径、漂移速度和换色周期。`NexioFlowBackground.os3(seconds: clock, dark: dark, tablet: tablet)` 按设备和外观选择 NexioUI 原版的三组渐变色。

`NexioFlowInk` 让文字或图标随背景的光斑变色。将同一个 `NexioFlowBackground` 实例传给 `background`，用 `viewport` 和 `topCenter` 指定背景大小与内容顶部中心在背景中的位置。关闭动画后，文字和背景会一起停在当前相位。

`NexioProgressBar(progress: .6)` 显示带锥形光效的进度条，传入 `null` 时收成细线。组件会跟随文字方向和系统减少动态效果设置。

`NexioContentColors.of(context)` 提供说明文字色 `summary` 和操作图标色 `actions`，支持明暗主题与系统配色。

将 `NexioSheetHandle()` 放在可拖动面板的顶部。它在按下时放大，最后一根手指离开时回弹。开启减少动态效果后只改变颜色。面板继续负责处理拖动手势。

`NexioCardExpand(visible: expanded, builder: (context) => content)` 为条件显示的卡片内容提供高度弹簧、淡入淡出和渐变模糊。收起后释放子树，展开完成后关闭滤镜，支持中途反向和系统减少动态效果。

`NexioActionDropdown(title: name, items: actions)` 用于恢复或导出等一次性操作。需要显示选中值时使用 `NexioOptionDropdown`。

在设置页外包一层 `NexioPreferenceFocus(title: title, request: id, child: page)`，可滚动到指定标题的设置项并高亮两次。再次定位时递增 `id`。

需要玻璃背景时，传入 `NexioButton.surfaceBuilder` 即可包裹已排版的内容。回调接收上下文、底色、当前按压光斑和内容。背景和文字会一起跟随手指，点击范围保持固定。

普通正文按钮可传入 `fontWeight: FontWeight.normal`，弹窗的并排操作可用 `NexioButton("确定", flat: true, onPressed: save)`。

仅覆盖课表应用使用的组件，不提供 Kotlin 库的全部 API。

图标用法 `const NexioIcon(NexioSymbol.months, size: 24)`。图形来自 NexioUI 使用的 Miuix 矢量图标，包含文件夹、课表编辑、分栏控件、反馈、开发进度、个人资料、最近访问和收藏。`lib/icon_paths.dart` 保存 24 × 24 的 SVG 路径，首次绘制时解析，每个图标复用一份路径。

底部导航和侧栏共用 `NexioBar`。按下时滑块收缩并预览目标，松手时选择，取消时回到当前页。将 `direction` 设为 `Axis.vertical` 即可用于侧栏，也可传入以页为单位的 `position` 与页面动画同步。侧栏选中块左右留 4 dp，上下留 2 dp。每一项的 `label` 用作读屏名称，纯图标状态下也能识别。可用 `NexioSymbol.dockTop` 和 `NexioSymbol.dockSide` 表示移到顶栏和移回侧栏。

平板布局使用 `NexioTabletMotion`。让侧栏和内容区监听同一份 `NexioTabletFrame`，用 `expansion` 控制侧栏宽度、`slide` 平移内容、`lift` 移动上边沿、`shape` 改变面板形状。给 `item(index)` 传入按钮下标即可依次移动各项。开启系统减少动态效果时直接切到目标布局。

```dart
NexioBar(
  items: const [
    NexioBarItem(NexioSymbol.album, '今日'),
    NexioBarItem(NexioSymbol.months, '课程表'),
  ],
  index: selectedIndex,
  onSelected: (i) => setState(() => selectedIndex = i),
)
```

数字滚轮使用 `NexioPickerController(min: 0, max: 23, initial: 8, wrap: true)` 和 `NexioNumberPicker(controller: hour, label: '小时')`。设置 `axis: Axis.horizontal` 可横向滚动，左右键与阅读方向一致。松手后滚轮先减速再吸附到整行，再次触摸可随时打断。窗口或行高变化时保留选中的值。确认时读取 `hour.value` 即可获取滚动中最靠近中心的值。传入 `enabled: false` 可保留选中值并暂停滚动、键盘和无障碍调节。页面销毁时调用 `hour.dispose()`。

`NexioMorphMenu` 从触发按钮展开，支持点击、长按拖选和逐层返回。展开后可以直接滑选，移出或取消时不执行操作。超出可用高度的菜单保留滚动。通过 `group` 提供第二层选项，在标题处停留半秒切换层级。`surfaceBuilder` 接收面板圆角和 `NexioMenuPanel`，用 `panel.progress` 让背景跟随展开进度变化。

使用实时玻璃背景时，可启用 `isolateSubmenuBackdrop`。二级菜单会采样原页面与一级菜单文字，避免重复模糊底色。此时 `surfaceBuilder` 也会收到固定尺寸的空面板，用于单独绘制一级菜单背景。

```dart
NexioMorphMenu(
  label: '更多',
  items: [NexioMenuItem('管理', openManager)],
  child: const SizedBox.square(dimension: 42, child: Icon(Icons.more_vert)),
)
```

`NexioMonthCalendar` 提供月历。设置 `showHeader: false` 时跟随传入日期所在月，`padding` 可控制外边距。`mode` 可选单日、连续区间和双日期，双日期保留角色顺序。将 `onChanged` 收到的两个日期写回 `first` 和 `second`，区间模式下第二个日期为空表示正在选择终点。

将折叠进度传给 `NexioCollapsibleTitle` 的 `collapsedFraction`，展开为 0，收起为 1。紧凑标题会按原版弹簧参数从下方淡入。将 `NexioCollapsiblePhysics(extent: travel, parent: physics)` 用于折叠标题所在的滚动视图。`travel` 是展开与收起的高度差，松手并结束惯性后，标题会吸附到较近的一端。

标题随系统字号缩放时，用 `scrollBehavior: ScrollConfiguration.of(context).copyWith(physics: titlePhysics)` 传入折叠参数，已打开的页面也能更新吸附位置。

日期使用 `NexioDateController(initialDate)` 和 `NexioDatePicker(controller: date)`。年份默认有边界，控制器可传入 `wrapYear: true` 循环。月份和闰年变化时会修正日期，确认时读取 `date.value`。每年重复的日期可隐藏年份，传入闰年作为基准。页面销毁时调用 `date.dispose()`。

使用系统配色时，传入 `nexioTheme(colorScheme: colors)`。界面背景、卡片、文字和按钮会随配色一起变化。

`NexioRangeGrid` 的编号从 1 开始。点按格子切换选中，长按后滑动可追加连续区间，滑回起点可撤回本次追加。用 `fixedAnchor` 固定一端，`enabled` 限制可点选的格子。单选时传入 `multiple: false`。

展开的平板侧栏可用 `NexioBar.itemBuilder` 横排图标和文字，保留拖动、键盘焦点和选中状态。

说明弹窗可将提示文字传给 `NexioMorphMenu` 的 `description`，把 `items` 设为空列表。

设置页可用 `NexioOptionDropdown<int>(title: '视图', value: mode, options: const {0: '周', 1: '月'}, onChanged: changeView)`。传入与 `options` 共用键的 `summaries` 可在各选项下显示说明。点击整行或长按拖选，菜单会避开键盘和折叠屏铰链。长列表按八行高度滚动，可通过 `maxHeight` 进一步限制菜单高度。

将同一条 0 到 1 的动画传给上层的 `NexioPageSlide` 和下层的 `NexioPageSlide.behind`，即可同步滑动、压暗和视差。手势拖动时直接更新 `AnimationController.value`，松手后用 `NexioPageSlide.settle(controller, open: true)` 沿原曲线继续。传入 `open: false` 可平滑返回。

全屏页面可在 `TransitionRoute.createSimulation` 中返回 `NexioPageSlide.flight(animation!.value, open: forward)`，把同一个进度传给前后两层。入场 600 ms，退出 320 ms，中途返回会从当前画面接着走。上层的 `corners` 可传入屏幕四角半径，默认 20，静止时关闭裁剪。

用 `NexioMorphBackdrop` 的 `behind` 包住背景页，用 `source` 包住展开按钮。路由开始后调用 `follow`，将 `capture()` 得到的按钮图像和底色传给 `NexioMorphTransition` 的 `sourceImage` 和 `capsule`。路由销毁时释放图像，页面销毁时释放背景控制器。

从卡片展开透明路由时，在推入路由后创建 `final motion = NexioCardMotion(route)`，并调用 `NexioMorphBackdrop.maybeOf(context)?.followCard(motion)`。原卡片和浮层分别用 `motion.sourceOpacity` 和 `motion.overlayOpacity` 控制淡入淡出。收回卡片时，背景会自动释放快照。若要在卡片归位后立即结束路由，将返回时长设为 `NexioCardMotion.returnDuration(transitionDuration)`，并把 `motion.flight` 传给形变组件，保持原有弹簧速度。

`NexioFlipTransition` 将卡片翻转展开为整页。传入路由内的 `anchor` 矩形、`front` 卡片快照和线性路由动画，使用 `openDuration` 与 `closeDuration` 分别控制进入和返回。页面展开后即恢复实时绘制，路由销毁时由调用方释放卡片快照。

`NexioMorphTransition` 让卡片从点按位置展开并在返回时收起。将全局逻辑像素矩形传入 `anchor`，将路由动画传入 `animation`。多张卡片可用 `index` 和 `count` 错开时间，已有弹簧曲线时可设 `preEased: true`。对文字卡片可将 `containColor` 设为卡片底色，展开时所有文字会随可用区域缩放。

固定顶栏和内容区放入同一个 `NexioTopBarMaterial`，用 `NexioTopBarScroll` 包住纵向列表。列表滚过 10 个逻辑像素后，顶栏遮罩和按钮可通过 `FadeTransition(opacity: NexioTopBarMaterial.progressOf(context), child: ...)` 同步显现。多栏可分别滚动，缓存的非当前页设为 `active: false`。搜索结果覆盖已滚动的列表时，可用 `backgroundOffset` 保留原列表位置对应的顶栏材质。
