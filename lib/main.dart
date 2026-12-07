import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart'; 
import 'core/router/app_router.dart';
import 'core/services/local_storage_service.dart';
import 'core/services/supabase_service.dart';
import 'core/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await initializeDateFormatting('id_ID', null);

  // Load environment variables safely
  try {
    await dotenv.load(fileName: 'assets/.env');
  } catch (e) {
    debugPrint(
        '[Main] Info: assets/.env tidak ditemukan, menggunakan variabel runtime.');
  }

  // Initialize local preferences
  await LocalStorageService.instance.init();

  // Initialize Supabase client
  await SupabaseService.instance.initialize();

  runApp(
    const ProviderScope(
      child: JastipAdminApp(),
    ),
  );
}

class JastipAdminApp extends ConsumerWidget {
  const JastipAdminApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (kReleaseMode && !SupabaseService.instance.isInitialized) {
      return MaterialApp(
        title: 'Jastip Admin',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Supabase belum terhubung. Pastikan assets/.env berisi '
                'SUPABASE_URL dan SUPABASE_ANON_KEY yang valid, lalu build '
                'ulang aplikasi.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      );
    }

    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'Jastip Admin',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: router,
    );
  }
}
