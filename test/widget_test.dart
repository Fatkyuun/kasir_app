import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:kasir_app/main.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  testWidgets('App smoke test renders HomeScreen', (WidgetTester tester) async {
    await tester.pumpWidget(const KasirApp());
    expect(find.byType(NavigationBar), findsOneWidget);
  });
}
