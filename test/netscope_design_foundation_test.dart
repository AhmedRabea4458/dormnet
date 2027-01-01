import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dormnet_mini/core/theme/netscope_design_system.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('NetScope Color System & Semantic ThemeExtension', () {
    test('Light theme exposes exact spec ColorScheme and semantic tokens', () {
      final theme = NetScopeTheme.light();
      final cs = theme.colorScheme;
      final semantic = theme.extension<NetScopeSemanticColors>()!;

      expect(cs.brightness, Brightness.light);
      expect(cs.primary, const Color(0xFF3525CD));
      expect(cs.secondary, const Color(0xFF712AE2));
      expect(cs.error, const Color(0xFFBF0715));
      expect(cs.surface, const Color(0xFFF5F7FC));
      expect(cs.surfaceContainerLowest, const Color(0xFFFFFFFF));
      expect(cs.surfaceContainerLow, const Color(0xFFEFF3FA));
      expect(cs.outlineVariant, const Color(0xFFD0D5E2));

      expect(semantic.warning, const Color(0xFF8F4A00));
      expect(semantic.monitoring, const Color(0xFF006E2D));
      expect(semantic.download, const Color(0xFF006398));
      expect(semantic.upload, const Color(0xFFA73A00));
      expect(semantic.analytics, const Color(0xFF732EE4));
    });

    test('Dark theme exposes exact spec ColorScheme and semantic tokens', () {
      final theme = NetScopeTheme.dark();
      final cs = theme.colorScheme;
      final semantic = theme.extension<NetScopeSemanticColors>()!;

      expect(cs.brightness, Brightness.dark);
      expect(cs.primary, const Color(0xFFC3C0FF));
      expect(cs.secondary, const Color(0xFFD2BBFF));
      expect(cs.error, const Color(0xFFFFB4AB));
      expect(cs.surface, const Color(0xFF0B111E));
      expect(cs.surfaceContainerLowest, const Color(0xFF070C16));
      expect(cs.surfaceContainerLow, const Color(0xFF11192A));
      expect(cs.outlineVariant, const Color(0xFF2A3447));

      expect(semantic.warning, const Color(0xFFFFB870));
      expect(semantic.monitoring, const Color(0xFF62DF7D));
      expect(semantic.download, const Color(0xFF93CCFF));
      expect(semantic.upload, const Color(0xFFFFB599));
      expect(semantic.analytics, const Color(0xFFD2BBFF));
    });

    test('NetScopeSemanticColors supports copyWith and smooth lerp', () {
      const custom = Color(0xFF123456);
      final copied = NetScopeSemanticColors.light.copyWith(monitoring: custom);
      expect(copied.monitoring, custom);
      expect(copied.download, NetScopeSemanticColors.light.download);

      final mid = NetScopeSemanticColors.light.lerp(
        NetScopeSemanticColors.dark,
        0.5,
      );
      expect(
        mid.monitoring,
        Color.lerp(
          NetScopeSemanticColors.light.monitoring,
          NetScopeSemanticColors.dark.monitoring,
          0.5,
        ),
      );
    });
  });

  group('NetScope Typography & Design Tokens', () {
    test('Typography configures families, Arabic fallbacks, and tabular nums',
        () {
      final theme = NetScopeTheme.light();
      final textTheme = theme.textTheme;
      final ext = theme.extension<NetScopeTextStyles>()!;

      expect(textTheme.displayLarge?.fontFamily, 'Red Hat Display');
      expect(textTheme.titleLarge?.fontFamily, 'Red Hat Display');
      expect(textTheme.bodyLarge?.fontFamily, 'Commissioner');
      expect(textTheme.labelLarge?.fontFamily, 'Commissioner');
      expect(ext.monoMd.fontFamily, 'Reddit Mono');

      // Arabic fallback chains must be present across all families
      expect(
        textTheme.titleLarge?.fontFamilyFallback,
        containsAll(<String>['IBM Plex Sans Arabic', 'Noto Sans Arabic']),
      );
      expect(
        textTheme.bodyMedium?.fontFamilyFallback,
        containsAll(<String>['IBM Plex Sans Arabic', 'Noto Sans Arabic']),
      );
      expect(
        ext.monoMd.fontFamilyFallback,
        containsAll(<String>['IBM Plex Sans Arabic', 'Noto Sans Arabic']),
      );

      // Tabular numerals enabled on mono and primary display metrics
      expect(
        ext.monoMd.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );
      expect(
        textTheme.displayLarge?.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );
    });

    test('Centralized design tokens match approved specification', () {
      expect(NetScopeTokens.spaceBase, 4.0);
      expect(NetScopeTokens.pageHorizontalMargin, 16.0);
      expect(NetScopeTokens.sectionSpacing, 20.0);
      expect(NetScopeTokens.radiusCard, 16.0);
      expect(NetScopeTokens.radiusInput, 12.0);
      expect(NetScopeTokens.radiusInnerCard, 12.0);
      expect(NetScopeTokens.radiusChip, 8.0);
      expect(NetScopeTokens.radiusPill, 9999.0);
      expect(NetScopeTokens.minTouchTarget, 48.0);
    });
  });

  group('ThemeMode Persistence & Global MaterialApp Updates', () {
    const channel = MethodChannel('com.dormnet/device');

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test('NativePrefsThemeModeStorage defaults to system and persists choices',
        () async {
      String? persistedRaw;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        switch (call.method) {
          case 'getThemeMode':
            return persistedRaw;
          case 'setThemeMode':
            persistedRaw = (call.arguments as Map)['mode'] as String?;
            return true;
        }
        return null;
      });

      const storage = NativePrefsThemeModeStorage();

      // Default when nothing stored
      expect(await storage.readThemeMode(), ThemeMode.system);

      await storage.writeThemeMode(ThemeMode.dark);
      expect(persistedRaw, 'dark');
      expect(await storage.readThemeMode(), ThemeMode.dark);

      await storage.writeThemeMode(ThemeMode.light);
      expect(persistedRaw, 'light');
      expect(await storage.readThemeMode(), ThemeMode.light);

      // Unknown / corrupt values fall back safely to system
      persistedRaw = 'unexpected_value';
      expect(await storage.readThemeMode(), ThemeMode.system);
    });

    testWidgets(
        'ThemeModeController updates MaterialApp, dialogs, and sheets globally',
        (tester) async {
      final storage = InMemoryThemeModeStorage(ThemeMode.system);
      final controller = ThemeModeController(storage: storage);
      await controller.load();
      expect(controller.themeMode, ThemeMode.system);

      await tester.pumpWidget(
        ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            return MaterialApp(
              theme: NetScopeTheme.light(),
              darkTheme: NetScopeTheme.dark(),
              themeMode: controller.themeMode,
              home: Builder(
                builder: (ctx) {
                  return Scaffold(
                    body: Column(
                      children: [
                        Text('Surface:${Theme.of(ctx).brightness.name}'),
                        FilledButton(
                          onPressed: () {
                            showDialog<void>(
                              context: ctx,
                              builder: (dCtx) => AlertDialog(
                                title: Text(
                                  'Dialog:${Theme.of(dCtx).brightness.name}',
                                ),
                              ),
                            );
                          },
                          child: const Text('Open Dialog'),
                        ),
                      ],
                    ),
                  );
                },
              ),
            );
          },
        ),
      );

      // Switch to Dark mode and verify persistence + global update
      await controller.setThemeMode(ThemeMode.dark);
      await tester.pumpAndSettle();

      expect(storage.current, ThemeMode.dark);
      expect(find.text('Surface:dark'), findsOneWidget);

      await tester.tap(find.text('Open Dialog'));
      await tester.pumpAndSettle();
      expect(find.text('Dialog:dark'), findsOneWidget);

      // Switch back to Light mode while dialog is open
      await controller.setThemeMode(ThemeMode.light);
      await tester.pumpAndSettle();
      expect(storage.current, ThemeMode.light);
      expect(find.text('Dialog:light'), findsOneWidget);
    });
  });

  group('Shared Components, 48dp Touch Targets & RTL Support', () {
    testWidgets(
        'NetScopeCard, NetScopeBadge, NetScopeSectionHeader, and buttons respect 48dp & RTL',
        (tester) async {
      var tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: NetScopeTheme.light(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: Padding(
                padding: NetScopeTokens.pagePadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const NetScopeSectionHeader(
                      title: 'حالة المراقبة',
                      subtitle: 'شبكة السكن',
                      icon: Icons.sensors_rounded,
                      trailing: NetScopeBadge.pill(
                        label: 'Monitoring',
                        role: NetScopeSemanticRole.monitoring,
                      ),
                    ),
                    const SizedBox(height: NetScopeTokens.spaceMd),
                    NetScopeCard(
                      onTap: () => tapped = true,
                      child: const Row(
                        children: [
                          NetScopeBadge(
                            label: '1.42 GB',
                            role: NetScopeSemanticRole.analytics,
                          ),
                          SizedBox(width: NetScopeTokens.spaceSm),
                          NetScopeBadge(
                            label: 'Download',
                            role: NetScopeSemanticRole.download,
                          ),
                          SizedBox(width: NetScopeTokens.spaceSm),
                          NetScopeBadge(
                            label: 'Upload',
                            role: NetScopeSemanticRole.upload,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: NetScopeTokens.spaceMd),
                    FilledButton(
                      onPressed: () {},
                      child: const Text('Start Monitoring'),
                    ),
                    const SizedBox(height: NetScopeTokens.spaceSm),
                    OutlinedButton(
                      onPressed: () {},
                      child: const Text('Configure'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('حالة المراقبة'), findsOneWidget);
      expect(find.text('Monitoring'), findsOneWidget);

      // Verify minimum 48dp interactive touch targets
      final primaryBtnSize = tester.getSize(find.byType(FilledButton));
      final secondaryBtnSize = tester.getSize(find.byType(OutlinedButton));
      final cardSize = tester.getSize(find.byType(NetScopeCard));

      expect(primaryBtnSize.height, greaterThanOrEqualTo(48.0));
      expect(secondaryBtnSize.height, greaterThanOrEqualTo(48.0));
      expect(cardSize.height, greaterThanOrEqualTo(48.0));

      // Verify RTL layout places leading header icon to the right of trailing badge
      final titleCenter = tester.getCenter(find.text('حالة المراقبة'));
      final badgeCenter = tester.getCenter(find.text('Monitoring'));
      expect(titleCenter.dx, greaterThan(badgeCenter.dx));

      await tester.tap(find.byType(NetScopeCard));
      expect(tapped, isTrue);
    });
  });
}
