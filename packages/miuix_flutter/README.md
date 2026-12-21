# Miuix Flutter

参考 [Miuix](https://github.com/miuix-kotlin-multiplatform/miuix) 的交互和模糊效果。开关支持单击、拖动和键盘操作。`MiuixSlider` 支持连续和分档调节，可用 `mark` 标记默认值。`ProgressiveBlur` 按区域渐变，建议限制在导航栏内。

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

`ProgressiveBlur` 可通过 `tintOpacity` 单独调节顶端着色强度。将 `sigma` 设为 0 时只保留渐变色。

渐进模糊可选 `ProgressiveBlur(style: ProgressiveBlurStyle.coui, sigma: 6.2, tintOpacity: .25)`。在支持着色器滤镜的 Impeller 上使用横纵两次采样，其余渲染器按相同曲线分层模糊。设置 `reverse: true` 可将模糊最强处移到底部。
