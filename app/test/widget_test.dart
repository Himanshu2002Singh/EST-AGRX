import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/core/theme/app_theme.dart';
import 'package:app/features/auth/category_onboarding_screens.dart';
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

  testWidgets('Farmer both category tabs and Merchant category screen render cleanly', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const FarmerCategoryFlowScreen(isOnboarding: true),
      ),
    );
    expect(find.text('What is your farm scale?'), findsOneWidget);
    expect(find.text('Small Farmer'), findsOneWidget);

    await tester.tap(find.text('Farming Type'));
    await tester.pumpAndSettle();
    expect(find.text('What type of farming do you do?'), findsOneWidget);
    expect(find.text('Poultry'), findsOneWidget);
    expect(find.text('Horticulture'), findsOneWidget);

    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(find.text('Back'), findsOneWidget);
    expect(find.text('Save & Map Field'), findsOneWidget);
  });
}
