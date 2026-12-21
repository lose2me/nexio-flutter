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

仅覆盖课表应用使用的组件，不提供 Kotlin 库的全部 API。

图标用法 `const NexioIcon(NexioSymbol.months, size: 24)`。选取自 NexioUI 使用的 Miuix 矢量图标，保留源文件版权信息。
