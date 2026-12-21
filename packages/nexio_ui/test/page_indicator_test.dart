// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexio_ui/nexio_ui.dart';

void main() {
  testWidgets(
    'page stretch preserves width, ignores reselects and follows the reading direction',
    (t) async {
      final selections = <int>[];
      Future<void> show(double page, {bool rtl = false}) => t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Directionality(
              textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
              child: NexioPageIndicator(
                labels: const ['one', 'two', 'three'],
                position: page,
                haptics: false,
                onSelected: selections.add,
              ),
            ),
          ),
        ),
      );
      final one = find.byTooltip('one'), two = find.byTooltip('two');
      await show(-.3);
      expect(t.getSize(one), const Size(24, 32));
      expect(t.getSize(two).width, 12);
      await t.tap(one);
      await t.tap(two);
      expect(selections, [1]);
      await show(.5);
      expect(t.getSize(one).width, 18);
      expect(t.getSize(two).width, 18);
      await show(4, rtl: true);
      expect(t.getCenter(one).dx, greaterThan(t.getCenter(two).dx));
      expect(t.getSize(find.byTooltip('three')).width, 24);
    },
  );

  testWidgets('a single page has no controls', (t) async {
    await t.pumpWidget(
      NexioPageIndicator(
        labels: const ['only'],
        position: 0,
        onSelected: (_) => fail('not tappable'),
      ),
    );
    expect(find.byType(NexioPress), findsNothing);
  });

  testWidgets(
    'a preference value of eight Han characters fits on one line with a subtitle',
    (t) async {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 328,
              child: NexioOptionDropdown<int>(
                title: '天气数据源',
                subtitle: '选择城市后显示天气',
                value: 0,
                options: const {0: '多源融合（推荐）'},
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      );
      expect(t.getSize(find.text('多源融合（推荐）')).height, lessThan(28));
    },
  );
}
