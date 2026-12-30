import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/main.dart';

void main() {
  testWidgets('Splash transitions to Login with Roles, Phone OTP & Google Sign-In', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const FarmerApp());

    // 1. Splash screen
    expect(find.text('EST Agrx'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2300));
    await tester.pumpAndSettle();

    // 2. Login screen (meeting requirements: Roles + Phone OTP + Google)
    expect(find.text('Select Role'), findsOneWidget);
    expect(find.text('Farmer'), findsOneWidget);
    expect(find.text('Merchant'), findsOneWidget);
    expect(find.text('Other'), findsOneWidget);
    expect(find.text('Send OTP'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);

    // 3. Tapping Merchant shows coming soon notice
    await tester.tap(find.text('Merchant'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Merchant (Buyer & Seller) dashboard is coming soon'),
      findsOneWidget,
    );
  });
}
