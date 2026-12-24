import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'config/app_constants.dart';
import 'config/firebase_config.dart';
import 'config/supabase_config.dart';
import 'models/book.dart';
import 'services/pwa_service.dart';
import 'theme/app_theme.dart';
import 'widgets/pwa_status_overlay.dart';

// Providers
import 'providers/auth_provider.dart';
import 'providers/dashboard_provider.dart';
import 'providers/books_provider.dart';
import 'providers/story_comic_provider.dart';
import 'providers/users_provider.dart';
import 'providers/master_files_provider.dart';
import 'providers/ai_assistant_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/language_provider.dart';

// Screens
import 'screens/splash_screen.dart';
import 'screens/admin_login_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/books_management_screen.dart';
import 'screens/add_edit_book_screen.dart';
import 'screens/story_comic_screen.dart';
import 'screens/user_directory_screen.dart';
import 'screens/sub_admin_directory_screen.dart';
import 'screens/admin_directory_screen.dart';
import 'screens/master_files_screen.dart';
import 'screens/cp08_screen.dart';
import 'screens/cp01_screen.dart';
import 'screens/cp15_screen.dart';
import 'screens/admin_profile_screen.dart';
import 'screens/due_books_screen.dart';
import 'screens/book_requests_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/library_ai_assistant_screen.dart';
import 'screens/app_lock_screen.dart';
import 'screens/app_update_screen.dart';
import 'services/app_lock_controller.dart';
import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Set Android status bar and navigation bar styling
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  // Initialize Firebase and Supabase with existing project credentials
  await FirebaseConfig.initialize();
  await SupabaseConfig.initialize();

  // Initialize Android local notifications with sound channel
  await NotificationService().initialize();

  // Initialize Web PWA install/update listener
  if (kIsWeb) {
    await PwaService.instance.initialize();
  }

  // Load saved appearance preference synchronously before first frame
  String savedThemeSetting = 'Light';
  try {
    final prefs = await SharedPreferences.getInstance();
    savedThemeSetting = prefs.getString('admin_appearance_theme') ?? 'Light';
  } catch (_) {}

  runApp(NTTFBookSphereAdminApp(initialThemeSetting: savedThemeSetting));
}

class NTTFBookSphereAdminApp extends StatefulWidget {
  final String? initialThemeSetting;

  const NTTFBookSphereAdminApp({super.key, this.initialThemeSetting});

  @override
  State<NTTFBookSphereAdminApp> createState() => _NTTFBookSphereAdminAppState();
}

class _NTTFBookSphereAdminAppState extends State<NTTFBookSphereAdminApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      AppLockController.instance.onAppPaused();
    } else if (state == AppLifecycleState.resumed) {
      AppLockController.instance.handleAppResumed(
        lockScreenBuilder: (ctx) => AppLockScreen(
          isResumeLock: true,
          onUnlocked: () {
            final nav = AppLockController.instance.navigatorKey.currentState;
            if (nav != null && nav.canPop()) {
              nav.pop();
            } else {
              Navigator.pushReplacementNamed(ctx, '/dashboard');
            }
          },
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => DashboardProvider()),
        ChangeNotifierProvider(create: (_) => BooksProvider()),
        ChangeNotifierProvider(create: (_) => StoryComicProvider()),
        ChangeNotifierProvider(create: (_) => UsersProvider()),
        ChangeNotifierProvider(create: (_) => MasterFilesProvider()),
        ChangeNotifierProvider(create: (_) => AiAssistantProvider()),
        ChangeNotifierProvider(
          create: (_) => ThemeProvider(initialSetting: widget.initialThemeSetting),
        ),
        ChangeNotifierProvider(create: (_) => LanguageProvider()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProv, child) {
          return MaterialApp(
            navigatorKey: AppLockController.instance.navigatorKey,
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeProv.themeMode,
            builder: (context, child) {
              final isDark = Theme.of(context).brightness == Brightness.dark;
              final overlayStyle = isDark
                  ? const SystemUiOverlayStyle(
                      statusBarColor: Colors.transparent,
                      statusBarIconBrightness: Brightness.light,
                      statusBarBrightness: Brightness.dark,
                      systemNavigationBarColor: AppConstants.darkBgMain,
                      systemNavigationBarIconBrightness: Brightness.light,
                    )
                  : const SystemUiOverlayStyle(
                      statusBarColor: Colors.transparent,
                      statusBarIconBrightness: Brightness.dark,
                      statusBarBrightness: Brightness.light,
                      systemNavigationBarColor: Colors.white,
                      systemNavigationBarIconBrightness: Brightness.dark,
                    );
              return AnnotatedRegion<SystemUiOverlayStyle>(
                value: overlayStyle,
                child: PwaStatusOverlay(
                  child: child ?? const SizedBox.shrink(),
                ),
              );
            },
            initialRoute: '/splash',
            routes: {
              '/splash': (context) => const SplashScreen(),
              '/login': (context) => const AdminLoginScreen(),
              '/dashboard': (context) => const DashboardScreen(),
              '/books': (context) => const BooksManagementScreen(),
              '/story-comics': (context) => const StoryComicScreen(),
              '/users': (context) => const UserDirectoryScreen(),
              '/sub-admins': (context) => const SubAdminDirectoryScreen(),
              '/admins': (context) => const AdminDirectoryScreen(),
              '/master-files': (context) => const MasterFilesScreen(),
              '/cp08': (context) => const CP08Screen(),
              '/cp01': (context) => const CP01Screen(),
              '/cp15': (context) => const CP15Screen(),
              '/profile': (context) => const AdminProfileScreen(),
              '/due-books': (context) => const DueBooksScreen(),
              '/book-requests': (context) => const BookRequestsScreen(),
              '/settings': (context) => const SettingsScreen(),
              '/ai-assistant': (context) => const LibraryAiAssistantScreen(),
              '/lock': (context) => const AppLockScreen(),
              '/update': (context) => const AppUpdateScreen(),
            },
            onGenerateRoute: (settings) {
              if (settings.name == '/add-edit-book') {
                final book = settings.arguments as Book?;
                return MaterialPageRoute(
                  builder: (context) => AddEditBookScreen(book: book),
                );
              }
              return null;
            },
            onUnknownRoute: (settings) {
              return MaterialPageRoute(
                builder: (context) => const SplashScreen(),
              );
            },
          );
        },
      ),
    );
  }
}
