import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gas_distribution_app/main.dart';
import 'package:gas_distribution_app/models/gas_models.dart';
import 'package:gas_distribution_app/screens/home_screen.dart';

void main() {
  testWidgets('App renders bootstrap indicator', (tester) async {
    await tester.pumpWidget(const GasDistributionApp());
    expect(find.byType(CupertinoActivityIndicator), findsOneWidget);
  });

  testWidgets('HomeScreen shows role tiles for user', (tester) async {
    const home = HomeState(
      user: 'Dilani Perera',
      roles: ['driver', 'supervisor', 'security', 'manager', 'cashier'],
      trips: [],
      cylinderTypes: ['12.5 kg', '5 kg'],
      saleTypes: ['Refill'],
      complaintTypes: ['Gas Quantity'],
    );
    await tester.pumpWidget(
      const CupertinoApp(home: HomeScreen(initialHome: home)),
    );
    expect(find.text('Sell Gas'), findsOneWidget);
    expect(find.text('Yard Trips'), findsOneWidget);
    expect(find.text('Gate Check'), findsOneWidget);
    expect(find.text('Decisions'), findsOneWidget);
    expect(find.text('Cash Settlement'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Float & Balances'), 200);
    expect(find.text('Float & Balances'), findsOneWidget);
  });
}
