import 'package:event_rental_app/app.dart';
import 'package:event_rental_app/core/router/app_router.dart';
import 'package:event_rental_app/core/router/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('aplikasi menampilkan dashboard dan route modul tersedia', (
    tester,
  ) async {
    addTearDown(() => appRouter.go(AppRoutes.dashboard));

    await tester.pumpWidget(const ProviderScope(child: EventRentApp()));
    await tester.pumpAndSettle();

    expect(find.text('Selamat datang di EventRent'), findsOneWidget);
    expect(find.text('Inventaris'), findsWidgets);
    expect(find.text('Pelanggan'), findsWidgets);
    expect(find.text('Booking'), findsWidgets);
    expect(find.text('Pengembalian'), findsWidgets);
    expect(find.text('Laporan'), findsWidgets);

    await tester.tap(find.widgetWithText(Card, 'Booking'));
    await tester.pumpAndSettle();

    expect(find.textContaining('dikembangkan oleh Diktu'), findsOneWidget);
    expect(find.byIcon(Icons.event_available_outlined), findsWidgets);
  });
}
