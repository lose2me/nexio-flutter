// Copyright 2025, compose-miuix-ui contributors
// SPDX-License-Identifier: Apache-2.0
// Ported from NexioUI. Coordinates normalized to Flutter's 24-unit canvas.
import 'package:flutter/widgets.dart';
import 'package:path_parsing/path_parsing.dart';

part 'icon_paths.dart';

enum NexioSymbol {
  add,
  addFolder,
  back,
  settings,
  months,
  album,
  more,
  convertFile,
  gridView,
  background,
  backup,
  layers,
  close,
  ok,
  check,
  search,
  edit,
  share,
  delete,
  location,
  all,
  cloudFill,
  chevronForward,
  chevronBackward,
  expandMore,
  expandLess,
  alarm,
  copy,
  paste,
  pin,
  refresh,
  download,
  image,
  notes,
  play,
  remove,
  rename,
  replace,
  info,
  hide,
  show,
  sort,
  update,
  arrowUpDown,
  years,
  contacts,
  folder,
  folderFill,
  moveFile,
  forward,
  sidebar,
  horizontalSplit,
  verticalSplit,
  normalClose,
  singlePane,
  favoritesFill,
  tasks,
  messages,
  recent,
  contactsCircle,
  searchField,
  preferenceArrow,
  dockTop,
  dockSide,
}

class NexioIcon extends StatelessWidget {
  const NexioIcon(
    this.symbol, {
    super.key,
    this.color,
    this.size = 24,
    this.label,
  });
  final NexioSymbol symbol;
  final Color? color;
  final double size;
  final String? label;
  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    child: CustomPaint(
      size: Size.square(size),
      painter: _IconPainter(
        symbol,
        color ?? IconTheme.of(context).color ?? const Color(0xff111111),
      ),
    ),
  );
}

class _IconPainter extends CustomPainter {
  _IconPainter(this.symbol, this.color);
  final NexioSymbol symbol;
  final Color color;
  static final Map<NexioSymbol, Path> _paths = {};
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    canvas.drawPath(
      _paths.putIfAbsent(symbol, () => _path(symbol)),
      Paint()..color = color,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_IconPainter oldDelegate) =>
      oldDelegate.symbol != symbol || oldDelegate.color != color;

  Path _path(NexioSymbol symbol) {
    final writer = _PathWriter();
    writeSvgPathDataToPath(_pathData(symbol), writer);
    if (symbol == NexioSymbol.arrowUpDown ||
        symbol == NexioSymbol.dockTop ||
        symbol == NexioSymbol.searchField) {
      writer.path.fillType = PathFillType.evenOdd;
    }
    return writer.path;
  }
}

class _PathWriter implements PathProxy {
  final path = Path();
  @override
  void moveTo(double x, double y) => path.moveTo(x, y);
  @override
  void lineTo(double x, double y) => path.lineTo(x, y);
  @override
  void cubicTo(
    double x1,
    double y1,
    double x2,
    double y2,
    double x,
    double y,
  ) => path.cubicTo(x1, y1, x2, y2, x, y);
  @override
  void close() => path.close();
}
