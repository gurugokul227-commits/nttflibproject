// ignore_for_file: subtype_of_sealed_class

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_admin_app/config/app_constants.dart';
import 'package:flutter_admin_app/models/admin_user.dart';
import 'package:flutter_admin_app/models/book.dart';
import 'package:flutter_admin_app/models/notification_item.dart';
import 'package:flutter_admin_app/models/student_user.dart';
import 'package:flutter_admin_app/models/sub_admin_user.dart';
import 'package:flutter_admin_app/providers/ai_assistant_provider.dart';
import 'package:flutter_admin_app/providers/auth_provider.dart';
import 'package:flutter_admin_app/providers/dashboard_provider.dart';
import 'package:flutter_admin_app/providers/language_provider.dart';
import 'package:flutter_admin_app/providers/theme_provider.dart';
import 'package:flutter_admin_app/providers/users_provider.dart';
import 'package:flutter_admin_app/screens/app_update_screen.dart';
import 'package:flutter_admin_app/screens/settings_screen.dart';
import 'package:flutter_admin_app/theme/app_theme.dart';
import 'package:flutter_admin_app/widgets/add_sub_admin_dialog.dart';
import 'package:flutter_admin_app/widgets/book_card.dart';
import 'package:flutter_admin_app/widgets/confirm_dialog.dart';
import 'package:flutter_admin_app/widgets/custom_bottom_nav.dart';
import 'package:flutter_admin_app/widgets/custom_nav_drawer.dart';
import 'package:flutter_admin_app/widgets/stat_card.dart';

class _TestAuthProvider extends ChangeNotifier implements AuthProvider {
  @override
  AdminUser? get currentAdmin => AdminUser(
        uid: '',
        displayName: 'Guru Admin',
        email: 'admin@nttf.co.in',
        branch: 'BTC',
      );

  @override
  bool get isAuthenticated => true;

  @override
  Future<void> signOut() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestLanguageProvider extends ChangeNotifier implements LanguageProvider {
  @override
  String get currentLanguage => 'en';

  @override
  String t(String key, [String? fallback]) => fallback ?? key;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestAiProvider extends ChangeNotifier implements AiAssistantProvider {
  @override
  bool get isOnline => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestDashboardProvider extends ChangeNotifier implements DashboardProvider {
  @override
  int get unreadNotificationsCount => 1;

  @override
  List<NotificationItem> get recentActivities => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestUsersProvider extends ChangeNotifier implements UsersProvider {
  @override
  bool get isLoading => false;

  @override
  String get searchQuery => '';

  @override
  List<AdminUser> get admins => const [];

  @override
  List<SubAdminUser> get subAdmins => const [];

  @override
  List<StudentUser> get students => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _wrapWithApp({
  required ThemeProvider themeProvider,
  required Widget home,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: _TestAuthProvider()),
      ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider),
      ChangeNotifierProvider<LanguageProvider>.value(value: _TestLanguageProvider()),
      ChangeNotifierProvider<AiAssistantProvider>.value(value: _TestAiProvider()),
      ChangeNotifierProvider<DashboardProvider>.value(value: _TestDashboardProvider()),
      ChangeNotifierProvider<UsersProvider>.value(value: _TestUsersProvider()),
    ],
    child: Consumer<ThemeProvider>(
      builder: (_, prov, _) => MaterialApp(
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: prov.themeMode,
        home: home,
      ),
    ),
  );
}

double _contrastRatio(Color fg, Color bg) {
  final l1 = fg.computeLuminance();
  final l2 = bg.computeLuminance();
  final lighter = l1 > l2 ? l1 : l2;
  final darker = l1 > l2 ? l2 : l1;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('Centralized dark and light ThemeData tokens', () {
    test('darkTheme matches exact professional palette without blue-grey surfaces', () {
      final dark = AppTheme.darkTheme;
      expect(dark.brightness, Brightness.dark);
      expect(dark.scaffoldBackgroundColor, const Color(0xFF0B0F14));
      expect(dark.canvasColor, const Color(0xFF111820));
      expect(dark.cardColor, const Color(0xFF171F29));
      expect(dark.cardTheme.color, const Color(0xFF171F29));
      expect(dark.dialogTheme.backgroundColor, const Color(0xFF171F29));
      expect(dark.bottomSheetTheme.backgroundColor, const Color(0xFF171F29));
      expect(dark.popupMenuTheme.color, const Color(0xFF1D2733));
      expect(dark.colorScheme.surfaceContainerHigh, const Color(0xFF1D2733));
      expect(dark.dividerColor, const Color(0xFF2A3542));
      expect(dark.appBarTheme.backgroundColor, const Color(0xFF111820));
      expect(dark.bottomNavigationBarTheme.backgroundColor, const Color(0xFF111820));
      expect(dark.drawerTheme.backgroundColor, const Color(0xFF111820));
      expect(dark.inputDecorationTheme.fillColor, const Color(0xFF111820));
    });

    test('lightTheme preserves original light palette intact', () {
      final light = AppTheme.lightTheme;
      expect(light.brightness, Brightness.light);
      expect(light.scaffoldBackgroundColor, AppConstants.bgLight);
      expect(light.cardTheme.color, AppConstants.cardWhite);
      expect(light.appBarTheme.backgroundColor, Colors.white);
      expect(light.inputDecorationTheme.fillColor, Colors.white);
    });

    test('dark palette text contrast exceeds WCAG AA thresholds', () {
      expect(
        _contrastRatio(AppConstants.darkTextPrimary, AppConstants.darkBgMain),
        greaterThan(15.0),
      );
      expect(
        _contrastRatio(AppConstants.darkTextPrimary, AppConstants.darkCard),
        greaterThan(12.0),
      );
      expect(
        _contrastRatio(AppConstants.darkTextSecondary, AppConstants.darkBgMain),
        greaterThan(7.0),
      );
      expect(
        _contrastRatio(AppConstants.darkTextSecondary, AppConstants.darkCard),
        greaterThan(5.5),
      );
    });
  });

  group('Theme preference switching and persistence', () {
    test('persists Light, Dark, and System selections across simulated restarts & logout/login', () async {
      final provider = ThemeProvider(initialSetting: 'Light', loadOnInit: false);
      expect(provider.themeMode, ThemeMode.light);

      await provider.setTheme('Dark');
      expect(provider.themeMode, ThemeMode.dark);

      // Simulate cold restart reading SharedPreferences
      final restarted = ThemeProvider();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(restarted.currentSetting, 'Dark');
      expect(restarted.themeMode, ThemeMode.dark);

      // Simulate logout + subsequent login session
      restarted.setAdminUid(null);
      restarted.setAdminUid('');
      expect(restarted.themeMode, ThemeMode.dark);

      await restarted.setTheme('System');
      expect(restarted.themeMode, ThemeMode.system);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('admin_appearance_theme'), 'System');
    });

    testWidgets('SettingsScreen switches whole app immediately between Dark and Light mode', (tester) async {
      final themeProv = ThemeProvider(initialSetting: 'Light', loadOnInit: false);

      await tester.pumpWidget(
        _wrapWithApp(
          themeProvider: themeProv,
          home: const SettingsScreen(isWebOverride: false),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Light Mode initially
      Scaffold scaffoldLight = tester.widget(find.byType(Scaffold).first);
      expect(scaffoldLight.backgroundColor, AppConstants.bgLight);

      // Switch to Dark Mode
      final darkOption = find.text('Dark');
      await tester.scrollUntilVisible(darkOption, 200);
      await tester.tap(darkOption);
      await tester.pumpAndSettle();

      expect(themeProv.themeMode, ThemeMode.dark);
      Scaffold scaffoldDark = tester.widget(find.byType(Scaffold).first);
      expect(scaffoldDark.backgroundColor, AppConstants.darkBgMain);

      // Switch back to Light Mode
      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();

      expect(themeProv.themeMode, ThemeMode.light);
      Scaffold scaffoldRestored = tester.widget(find.byType(Scaffold).first);
      expect(scaffoldRestored.backgroundColor, AppConstants.bgLight);
    });
  });

  group('Core components render dark and light surfaces consistently', () {
    testWidgets('Navigation bar, drawer, cards, dialogs, and update screen follow Dark Mode', (tester) async {
      final themeProv = ThemeProvider(initialSetting: 'Dark', loadOnInit: false);

      final sampleBook = Book(
        id: 'b1',
        title: 'Embedded Systems Design',
        author: 'NTTF Faculty',
        description: 'Diploma handbook',
        qty: 4,
        status: 'Available',
        branch: 'BTC',
        coverImageBase64: '',
      );

      await tester.pumpWidget(
        _wrapWithApp(
          themeProvider: themeProv,
          home: Scaffold(
            drawer: const CustomNavDrawer(currentRoute: '/dashboard'),
            bottomNavigationBar: const CustomBottomNav(currentIndex: 0),
            body: ListView(
              children: [
                const StatCard(
                  title: 'Total Books',
                  value: '120',
                  icon: Icons.menu_book_rounded,
                  iconColor: AppConstants.darkAccentBlue,
                ),
                BookCard(book: sampleBook),
                Builder(
                  builder: (ctx) => ElevatedButton(
                    onPressed: () => ConfirmDialog.show(
                      ctx,
                      title: 'Confirm Action',
                      message: 'Proceed with test?',
                    ),
                    child: const Text('Open Confirm'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Total Books'), findsOneWidget);
      expect(find.text('Embedded Systems Design'), findsNWidgets(2));
      final Text titleWidget = tester.widgetList<Text>(find.text('Embedded Systems Design')).last;
      expect(titleWidget.style?.color, AppConstants.darkTextPrimary);

      // Open AddSubAdminDialog in Dark Mode and confirm dark card surface
      await tester.pumpWidget(
        _wrapWithApp(
          themeProvider: themeProv,
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => AddSubAdminDialog.show(ctx),
                child: const Text('Open Add SubAdmin'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open Add SubAdmin'));
      await tester.pumpAndSettle();
      final Dialog subAdminDialog = tester.widget(find.byType(Dialog));
      expect(subAdminDialog.backgroundColor, AppConstants.darkCard);
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      // Re-mount navigation + card view for Drawer & ConfirmDialog checks
      await tester.pumpWidget(
        _wrapWithApp(
          themeProvider: themeProv,
          home: Scaffold(
            drawer: const CustomNavDrawer(currentRoute: '/dashboard'),
            bottomNavigationBar: const CustomBottomNav(currentIndex: 0),
            body: ListView(
              children: [
                const StatCard(
                  title: 'Total Books',
                  value: '120',
                  icon: Icons.menu_book_rounded,
                  iconColor: AppConstants.darkAccentBlue,
                ),
                BookCard(book: sampleBook),
                Builder(
                  builder: (ctx) => ElevatedButton(
                    onPressed: () => ConfirmDialog.show(
                      ctx,
                      title: 'Confirm Action',
                      message: 'Proceed with test?',
                    ),
                    child: const Text('Open Confirm'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open drawer in Dark Mode
      final ScaffoldState state = tester.firstState(find.byType(Scaffold));
      state.openDrawer();
      await tester.pumpAndSettle();
      final Drawer drawerWidget = tester.widget(find.byType(Drawer));
      expect(drawerWidget.backgroundColor, AppConstants.darkBgSecondary);

      // Dismiss drawer & open ConfirmDialog in Dark Mode
      Navigator.of(tester.element(find.byType(Drawer))).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open Confirm'));
      await tester.pumpAndSettle();
      expect(find.text('Confirm Action'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // AppUpdateScreen renders cleanly with dark background
      await tester.pumpWidget(
        _wrapWithApp(
          themeProvider: themeProv,
          home: const AppUpdateScreen(),
        ),
      );
      await tester.pump();
      final Scaffold updateScaffold = tester.widget(find.byType(Scaffold).first);
      expect(updateScaffold.backgroundColor, AppConstants.darkBgMain);
    });
  });
}
