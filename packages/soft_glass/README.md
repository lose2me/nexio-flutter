# Soft Glass

参考 [SoftGlass](https://github.com/HaoZai000/SoftGlass) 重写的 Flutter 背景滤镜。Impeller 上使用片段着色器采样、折射和照明，其他后端自动使用模糊。各后端共用沿连续圆角绘制的边缘高光。`rim` 控制高光，`edgeThickness` 调节边缘宽度。可在首帧前调用 `await SoftGlass.preload()`。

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

`GlassMaterial.frost` 仅模糊底层，`GlassMaterial.solid` 绘制实色。切换材质时输入框可保留草稿。

仅覆盖课表应用使用的组件，不提供 Kotlin 库的全部 API。
