import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jastip_admin/features/auth/presentation/login_screen.dart';

void main() {
  testWidgets('LoginScreen renders branding, email, password, and submit button', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: LoginScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify presence of title and header
    expect(find.text('Jastip Admin'), findsOneWidget);
    expect(find.text('Aplikasi Administrasi & Operasional Belanja Jastip'), findsOneWidget);
    expect(find.text('Masuk ke Akun Admin'), findsOneWidget);

    // Verify fields
    expect(find.text('Email Admin'), findsOneWidget);
    expect(find.text('nama@jastip.id'), findsOneWidget);
    expect(find.text('Kata Sandi'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(find.text('Masuk ke Sistem'), findsOneWidget);
  });
}
