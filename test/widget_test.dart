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

  testWidgets('floating dock renders and selects', (tester) async {
    var selected = 0;
    await tester.pumpWidget(MaterialApp(
      theme: appTheme(),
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
  });

  testWidgets('count-up and pill choice render', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: appTheme(),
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

  testWidgets('avatar is a 30% rounded square; glyph is placeholder-only',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: appTheme(),
      home: const Scaffold(body: Center(child: AvatarX(uid: '123456789', size: 50))),
    ));
    await tester.pump();
    // Rounded square: clip radius is 30% of the 50px size, no CircleAvatar.
    expect(find.byType(CircleAvatar), findsNothing);
    final clip = tester.widget<ClipRRect>(find.byType(ClipRRect).first);
    expect((clip.borderRadius as BorderRadius).topLeft.x, 15);
    // The person glyph exists only as the loading/error placeholder
    // (in tests the network image cannot load, so the placeholder shows).
    expect(find.byIcon(Icons.person_rounded), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });
}

void _noop() {}
