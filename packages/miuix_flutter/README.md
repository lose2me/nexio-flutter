# Miuix Flutter

在可回弹的列表中同时设置 `physics: MiuixBounce.fromDown` 和 `dragStartBehavior: DragStartBehavior.down`。手指轻微晃动仍可点击，一旦识别为拖动，列表会跟上从按下到当前的全部位移。短列表也可以回弹。

参考 [Miuix](https://github.com/miuix-kotlin-multiplatform/miuix) 的交互和模糊效果。开关支持单击、拖动和键盘操作。点击时滑块拉伸后回弹，拖动时跟随手指，松开后吸附到选定状态。启用系统减少动画时会直接切换。`MiuixSlider` 拖动时跟随手指，分档数值只在跨档时回调，可用 `mark` 标记默认值，`snapThreshold` 决定吸附范围占全长的比例。`ProgressiveBlur` 按组件的实际绘制区域计算渐变，支持分屏、带顶部间距的栏和反向渐变。需要 Flutter 3.41 或更高版本。

```yaml
dependencies:
  miuix_flutter:
    git:
      url: https://github.com/lose2me/nexio-flutter.git
      path: packages/miuix_flutter
      ref: main
```

```dart
import 'package:miuix_flutter/miuix_flutter.dart';

// build 方法中的用法
return MiuixSwitch(value: enabled, onChanged: (v) => setState(() => enabled = v));
```

仅覆盖课表应用使用的组件，不提供 Kotlin 库的全部 API。

`ProgressiveBlur` 可通过 `tintOpacity` 单独调节顶端着色强度。将 `sigma` 设为 0 时只保留渐变色。支持着色器滤镜的设备上，径向模糊和 COUI 模糊都只读取一次背景，再对同一份图像做两遍处理。

课表顶栏用 `ProgressiveBlur(style: ProgressiveBlurStyle.radial, sigma: 5.4, tintOpacity: .2)`，采样半径从 10.8 逻辑像素逐渐缩小到零。支持着色器滤镜的设备会对圆盘采样结果再做一次降噪。可提前调用 `ProgressiveBlur.preload(style: ProgressiveBlurStyle.radial)`，加载成功后新建顶栏首帧就能使用着色器。

也可选用 `ProgressiveBlur(style: ProgressiveBlurStyle.coui, sigma: 6.2, tintOpacity: .25)`。在支持着色器滤镜的 Impeller 上使用横纵两次采样，其余渲染器按相同曲线分层模糊。设置 `reverse: true` 可将模糊最强处移到底部。

使用 `fadeStart: .6` 可让前 60% 的区域保持完整模糊和着色，只在末端渐隐，适合包含标题和星期两行文字的固定栏。默认值 `0` 从边缘开始渐隐。
