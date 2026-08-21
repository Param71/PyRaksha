import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pyraksha_app/core/widgets/phone_layout_wrapper.dart';
import 'package:pyraksha_app/core/widgets/pyraksha_logo.dart';

void main() {
  testWidgets('PhoneLayoutWrapper and PyRakshaLogo render correctly', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PhoneLayoutWrapper(
          child: Scaffold(
            body: Center(
              child: PyRakshaLogo(size: 48),
            ),
          ),
        ),
      ),
    );

    expect(find.byType(PhoneLayoutWrapper), findsOneWidget);
    expect(find.byType(PyRakshaLogo), findsOneWidget);
  });
}
