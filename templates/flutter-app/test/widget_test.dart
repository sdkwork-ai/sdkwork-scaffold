import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:__DART_PACKAGE_NAME__/app.dart';

void main() {
  testWidgets('renders the SDKWork foundation shell', (WidgetTester tester) async {
    await tester.pumpWidget(const SdkworkApp());
    expect(find.text(appName), findsWidgets);
    expect(find.text('SDKWORK APPLICATION FOUNDATION'), findsOneWidget);
    expect(find.byType(Scaffold), findsOneWidget);
  });
}
