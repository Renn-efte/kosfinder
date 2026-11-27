import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/config/supabase_config.dart';
import 'package:kosfinder/main.dart';

void main() {
  group('SupabaseConfig', () {
    test('menolak SUPABASE_URL kosong', () {
      expect(
        SupabaseConfig.validate(url: '   ', anonKey: 'dummy-anon-key'),
        'SUPABASE_URL belum diatur melalui --dart-define.',
      );
    });

    test('menolak SUPABASE_URL yang tidak valid atau bukan HTTP/HTTPS', () {
      expect(
        SupabaseConfig.validate(url: 'not-a-url', anonKey: 'dummy-anon-key'),
        'SUPABASE_URL tidak valid.',
      );
      expect(
        SupabaseConfig.validate(
          url: 'ftp://example.supabase.co',
          anonKey: 'dummy-anon-key',
        ),
        'SUPABASE_URL tidak valid.',
      );
      expect(
        SupabaseConfig.validate(url: 'https://', anonKey: 'dummy-anon-key'),
        'SUPABASE_URL tidak valid.',
      );
    });

    test('menolak SUPABASE_ANON_KEY kosong', () {
      expect(
        SupabaseConfig.validate(
          url: 'https://example.supabase.co',
          anonKey: '',
        ),
        'SUPABASE_ANON_KEY belum diatur melalui --dart-define.',
      );
    });

    test('menerima URL HTTPS/HTTP valid dan anon key tidak kosong', () {
      expect(
        SupabaseConfig.validate(
          url: ' https://example.supabase.co ',
          anonKey: ' dummy-anon-key ',
        ),
        isNull,
      );
      expect(
        SupabaseConfig.validate(
          url: 'http://localhost:54321',
          anonKey: 'dummy-anon-key',
        ),
        isNull,
      );
    });

    test('initialize melempar StateError saat konfigurasi tidak valid', () async {
      await expectLater(
        () => SupabaseConfig.initialize(url: '', anonKey: ''),
        throwsA(isA<StateError>()),
      );
    });
  });

  group('MainShell & AboutScreen', () {
    testWidgets('menampilkan 3 tab dan identitas pengembang di tab About', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const KosFinderApp());

      expect(find.byType(NavigationDestination), findsNWidgets(3));
      expect(find.text('Jelajah'), findsWidgets);
      expect(find.text('Kos Saya'), findsOneWidget);
      expect(find.text('About'), findsOneWidget);

      await tester.tap(find.text('Kos Saya'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Halaman pengelolaan kos pemilik akan tersedia pada tahap berikutnya.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('About'));
      await tester.pumpAndSettle();
      expect(find.text('2415051073 - Derren Wardhana'), findsOneWidget);
    });

    testWidgets('menampilkan pesan error Supabase tanpa crash di tab Jelajah', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const KosFinderApp(
          supabaseError: 'SUPABASE_URL belum diatur melalui --dart-define.',
        ),
      );

      expect(
        find.textContaining('SUPABASE_URL belum diatur melalui --dart-define.'),
        findsOneWidget,
      );

      await tester.tap(find.text('About'));
      await tester.pumpAndSettle();
      expect(find.text('2415051073 - Derren Wardhana'), findsOneWidget);
    });
  });
}
