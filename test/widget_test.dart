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

  test('chart day labels: month name first and on the 1st', () {
    ChartBar bar(DateTime d) => ChartBar(date: d, likes: 1);
    // All five labels shown: the first becomes the month name, the
    // rest are day numbers — even across the month boundary, Dec 2
    // is not the 1st so it stays a number.
    expect(
      dayAxisLabels([
        bar(DateTime(2026, 11, 24)),
        bar(DateTime(2026, 11, 26)),
        bar(DateTime(2026, 11, 28)),
        bar(DateTime(2026, 11, 30)),
        bar(DateTime(2026, 12, 2)),
      ]),
      ['Nov', '26', '28', '30', '2'],
    );
    // A shown 1st-of-month label becomes the month name.
    expect(
      dayAxisLabels([
        bar(DateTime(2026, 11, 29)),
        bar(DateTime(2026, 11, 30)),
        bar(DateTime(2026, 12, 1)),
        bar(DateTime(2026, 12, 2)),
      ]),
      ['Nov', '30', 'Dec', '2'],
    );
  });

  test('chart day labels skip long series to at most 7', () {
    final bars = [
      for (var i = 0; i < 14; i++)
        ChartBar(
            date: DateTime(2026, 11, 24).add(Duration(days: i)), likes: 1),
    ];
    final labels = dayAxisLabels(bars);
    expect(labels.where((l) => l != null).length, 7);
    expect(labels[0], 'Nov'); // first shown = month name
    expect(labels[1], isNull); // skipped
    expect(labels[6], '30'); // Nov 30
    expect(labels[8], '2'); // Dec 2 (Dec 1 fell on a skipped slot)
  });

  test('chart month-year labels and loose date parsing', () {
    expect(monthYearLabel(DateTime(2026, 11, 1)), 'Nov 2026');
    expect(fullDateLabel(DateTime(2026, 11, 24)), '24 Nov 2026');
    expect(parseChartDate('2026-11-02'), DateTime(2026, 11, 2));
    expect(parseChartDate('2026-11'), DateTime(2026, 11, 1));
    // Week range label → the week's start date.
    expect(parseChartDate('Nov 2 – Nov 8, 2026'), DateTime(2026, 11, 2));
    expect(parseChartDate('Nov 1 – Nov 1, 2026'), DateTime(2026, 11, 1));
    // Month label → the 1st.
    expect(parseChartDate('November 2026'), DateTime(2026, 11, 1));
    // ISO week key → that week's Monday (W45 of 2026 starts Nov 2).
    expect(parseChartDate('2026-W45'), DateTime(2026, 11, 2));
    expect(parseChartDate('nonsense'), isNull);
    expect(parseChartDate(null), isNull);
  });

  test('period start date resolves from key or label', () {
    expect(periodStartDate({'key': '2026-11-02', 'label': 'x'}),
        DateTime(2026, 11, 2));
    expect(
        periodStartDate({'key': '', 'label': 'Nov 2 – Nov 8, 2026'}),
        DateTime(2026, 11, 2));
    expect(periodStartDate({'key': '2026-12', 'label': 'December 2026'}),
        DateTime(2026, 12, 1));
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
