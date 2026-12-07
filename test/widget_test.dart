import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tsun_controller/api.dart';
import 'package:tsun_controller/theme.dart';

void main() {
  test('fmtNum formats thousands', () {
    expect(fmtNum(0), '0');
    expect(fmtNum(220), '220');
    expect(fmtNum(1234567), '1,234,567');
  });
  test('asInt handles strings and nulls', () {
    expect(asInt(null), 0);
    expect(asInt('42'), 42);
    expect(asInt(3.9), 3);
  });
  test('default base url is the public dashboard', () {
    expect(kDefaultBaseUrl, 'https://likes.tsunstudio.cyou');
    expect(kServers, containsAll(['PK', 'IND', 'BR', 'US', 'SAC', 'NA', 'BD', 'RU']));
  });

  testWidgets('floating dock renders and selects in both themes',
      (tester) async {
    for (final theme in [pastelTheme(), monoTheme()]) {
      var selected = 0;
      await tester.pumpWidget(MaterialApp(
        theme: theme,
        home: StatefulBuilder(builder: (context, setState) => Scaffold(
          bottomNavigationBar: FloatingDock(
            index: selected,
            onSelect: (i) => setState(() => selected = i),
            items: const [
              DockItem(Icons.home, Icons.home, 'Home'),
              DockItem(Icons.favorite, Icons.favorite, 'Send'),
            ],
          ),
        )),
      ));
      expect(find.text('Home'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.favorite));
      await tester.pumpAndSettle();
      expect(selected, 1);
      expect(find.text('Send'), findsOneWidget);
    }
  });

  testWidgets('count-up and pill choice render', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: pastelTheme(),
      home: const Scaffold(
        body: Column(children: [
          CountUp(1234),
          PillChoice(label: 'PK', selected: true, onTap: _noop),
        ]),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('1,234'), findsOneWidget);
    expect(find.text('PK'), findsOneWidget);
  });
}

void _noop() {}
