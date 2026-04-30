import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyumbahub/widgets/nyumba_card.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  group('NyumbaCard', () {
    testWidgets('renders title', (tester) async {
      await tester.pumpWidget(_wrap(const NyumbaCard(title: 'Unit A1')));
      expect(find.text('Unit A1'), findsOneWidget);
    });

    testWidgets('renders subtitle when provided', (tester) async {
      await tester.pumpWidget(_wrap(
        const NyumbaCard(title: 'Unit A1', subtitle: 'UGX 500,000/mo'),
      ));
      expect(find.text('UGX 500,000/mo'), findsOneWidget);
    });

    testWidgets('does not render subtitle when omitted', (tester) async {
      await tester.pumpWidget(_wrap(const NyumbaCard(title: 'Unit A1')));
      expect(find.byType(Text), findsOneWidget); // only title
    });

    testWidgets('renders trailing widget', (tester) async {
      await tester.pumpWidget(_wrap(
        const NyumbaCard(
          title: 'Unit A1',
          trailing: Icon(Icons.chevron_right, key: Key('trailing')),
        ),
      ));
      expect(find.byKey(const Key('trailing')), findsOneWidget);
    });

    testWidgets('calls onTap when tapped', (tester) async {
      bool tapped = false;
      await tester.pumpWidget(_wrap(
        NyumbaCard(title: 'Unit A1', onTap: () => tapped = true),
      ));
      await tester.tap(find.byType(NyumbaCard));
      expect(tapped, true);
    });

    testWidgets('does not throw when onTap is null', (tester) async {
      await tester.pumpWidget(_wrap(const NyumbaCard(title: 'Unit A1')));
      await tester.tap(find.byType(NyumbaCard));
      // no exception
    });
  });
}
