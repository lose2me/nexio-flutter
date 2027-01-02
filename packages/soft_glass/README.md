# Soft Glass

参考 [SoftGlass](https://github.com/HaoZai000/SoftGlass) 重写的 Flutter 背景滤镜。实时滤镜在 Impeller 上使用片段着色器采样、折射和照明，其他后端自动使用模糊。柔光和液态两档沿连续圆角绘制边缘高光。设置 `card: true` 后，磨砂与无材质卡片也能单独绘制描边，无需启用折射。`rim` 控制高光，`edgeThickness` 调节边缘宽度。可在首帧前调用 `await SoftGlass.preload()`。

给同一组实时滤镜传入相同的 `backdropGroupKey`，可以让浮动按钮和引导弹窗一起采样按钮下方的背景。两个玻璃层需要相互折射时，请分别采样，保持默认的空值。

整页平移时，用 `GlassMotion(motion: controller, child: page)` 包住页面。即使页面在 `RepaintBoundary` 里，实时玻璃也会跟随位置变化。静态背景和不透明组件无需监听。

`GlassControl.action` 为悬浮文字按钮绘制与填充同色的阴影。`pressLight` 接收归一化位置、以短边为单位的光斑半径和按压进度，不透明模式也能显示按压反馈。

```yaml
dependencies:
  soft_glass:
    git:
      url: https://github.com/lose2me/nexio-flutter.git
      path: packages/soft_glass
      ref: main
```

```dart
import 'package:soft_glass/soft_glass.dart';

// build 方法中的用法
return const SoftGlass(radius: 28, blur: 14, refraction: 9, child: SizedBox(width: 180, height: 56));
```

| 材质 | 效果 |
| --- | --- |
| `GlassMaterial.soft` | 沿圆角法线折射，默认柔光 |
| `GlassMaterial.liquid` | 更窄的透镜边缘和更大位移，悬浮控件的模糊较轻 |
| `GlassMaterial.frost` | 仅模糊底层，关闭折射和边光 |
| `GlassMaterial.solid` | 绘制实色，关闭背景滤镜 |

悬浮导航条用 `SoftGlass(control: GlassControl.bar, child: ...)`，底部独立按钮用 `GlassControl.button`。顶栏圆按钮用 `GlassControl.toolbar`，阴影沿四周均匀扩散。三者都只在外侧投影，柔光和磨砂默认模糊半径为 6 dp，液态为 4 dp。用 `tint` 调整填充色，`blur` 覆盖半径。

从顶栏按钮展开的菜单用 `SoftGlass(control: GlassControl.menu, menuProgress: progress, child: panel)`。进度从 0 到 1 时，模糊半径分八步增加 6 dp，展开过半时切换为宽面板的折射边缘。实色菜单始终关闭模糊。

实时玻璃在同一个 `BackdropFilter` 中依次应用模糊、调色和折射，只采集一次背景。切换材质时输入框保留草稿。日程卡可用 `card: true` 配合 `refraction: 5`，使用较短的透镜、单独的明暗调色，并保留设定的背景模糊半径。

多张卡片共用静态壁纸时，用 `GlassBackdrop` 包住背景与前景，在卡片上设置 `useSharedBackdrop: true` 并保持两处 `blur` 相同。滚动和翻页自动对齐，额外的平移或缩放动画传给 `motion`。图片首帧尚未解码时设置 `loading: true`，卡片会保留内容和手势，跳过对空背景的模糊和折射。背景加载完成后取消 `loading`，裁剪或换图后更新 `revision`，播放动图时设 `enabled: false`。需要折射下方内容的浮层保留默认实时滤镜。

自 Flutter 3.41 起，可以用 `GlassBackdrop(usePyramid: true)` 为共享壁纸上的柔光或液态卡片启用分层采样。卡片需设置 `card: true` 与 `useSharedBackdrop: true`。加载图片时预取着色器，在共享纹理就绪前跳过每张卡片的独立滤镜。顶栏可通过 `GlassBackdrop.isLoadingOf(context)` 判断背景是否已就绪。

背景变化时 GPU 生成七级纹理，仅保留当前模糊半径对应的相邻层和一张低分辨率亮度参考图。卡片滚动时复用纹理，关闭折射仍保留调色。共享纹理就绪后，着色器负责边缘高光和透明度过渡，无需额外描边。普通悬浮控件无需开启此选项。

用 `GlassBud(visible: active, size: const Size(76, 44), child: content)` 为按钮添加弹出和收回动效。切换时保留组件，修改 `visible` 即可。侧向弹出的图标用 `control: GlassControl.button` 匹配旁边的按钮。指定 `accent` 后，按钮保持固定颜色，文字只做淡入，弹出过程中复用同一个玻璃滤镜。设置 `neighbor` 为相对于按钮静止位置左上角的底栏矩形，两者靠近时会短暂融合。也可在 `Stack` 的最后一层用 `GlassMelt` 连接两块胶囊。

`GlassBud.trailing` 让搜索框等面板与侧边按钮共用同一条弹簧曲线。`panel` 在收起时保留焦点和输入文字，`spacing` 控制按钮两侧的间隙。

仅覆盖课表应用使用的组件，不提供 Kotlin 库的全部 API。
