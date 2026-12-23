// Cấu hình điều hướng GoRouter cho 5 màn hình chính (responsive iPhone/iPad) và form thêm/sửa nhắc.

import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_flavor.dart';
import '../domain/entities/reminder.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'screens/medication_cabinet_screen.dart';
import 'screens/meds_settings_screen.dart';
import 'screens/meds_today_screen.dart';
import 'screens/onboarding_wizard_screen.dart';
import 'screens/preset_recommendation_screen.dart';
import 'screens/reminder_form_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/sleep_planner_screen.dart';
import 'screens/stats_screen.dart';

GoRouter createAppRouter({
  String initialLocation = '/home',
  bool? medsOnlyOverride,
}) {
  final rootNavigatorKey = GlobalKey<NavigatorState>();
  final isMedsOnly = medsOnlyOverride ?? AppFlavor.isMedsOnly;

  if (isMedsOnly) {
    return GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: initialLocation,
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return _AppShellScaffold(
              navigationShell: navigationShell,
              isMedsOnly: true,
            );
          },
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/meds-today',
                  builder: (context, state) => const MedsTodayScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/meds',
                  builder: (context, state) => const MedicationCabinetScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/meds-settings',
                  builder: (context, state) => const MedsSettingsScreen(),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/auth',
        builder: (context, state) => const AuthScreen(),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/onboarding',
        builder: (context, state) => const OnboardingWizardScreen(),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/onboarding/presets',
        builder: (context, state) {
          final draft = state.extra as OnboardingDraft?;
          return PresetRecommendationScreen(draft: draft);
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _AppShellScaffold(
            navigationShell: navigationShell,
            isMedsOnly: false,
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/meds',
                builder: (context, state) => const MedicationCabinetScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/sleep',
                builder: (context, state) => const SleepPlannerScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/stats',
                builder: (context, state) => const StatsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/reminder/new',
        builder: (context, state) => const ReminderFormScreen(),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/reminder/edit',
        builder: (context, state) {
          final reminder = state.extra as Reminder?;
          return ReminderFormScreen(initialReminder: reminder);
        },
      ),
    ],
  );
}

class _AppShellScaffold extends StatelessWidget {
  const _AppShellScaffold({
    required this.navigationShell,
    required this.isMedsOnly,
  });

  final StatefulNavigationShell navigationShell;
  final bool isMedsOnly;

  void _onSelect(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  static const _medsRailDestinations = [
    NavigationRailDestination(
      icon: Icon(LucideIcons.calendarCheck),
      selectedIcon: Icon(LucideIcons.calendarCheck),
      label: Text('Uống thuốc'),
    ),
    NavigationRailDestination(
      icon: Icon(LucideIcons.pill),
      selectedIcon: Icon(LucideIcons.pill),
      label: Text('Tủ thuốc'),
    ),
    NavigationRailDestination(
      icon: Icon(LucideIcons.settings),
      selectedIcon: Icon(LucideIcons.settings),
      label: Text('Cài đặt'),
    ),
  ];

  static const _medsBarDestinations = [
    NavigationDestination(
      icon: Icon(LucideIcons.calendarCheck),
      selectedIcon: Icon(LucideIcons.calendarCheck),
      label: 'Uống thuốc',
    ),
    NavigationDestination(
      icon: Icon(LucideIcons.pill),
      selectedIcon: Icon(LucideIcons.pill),
      label: 'Tủ thuốc',
    ),
    NavigationDestination(
      icon: Icon(LucideIcons.settings),
      selectedIcon: Icon(LucideIcons.settings),
      label: 'Cài đặt',
    ),
  ];

  static const _fullRailDestinations = [
    NavigationRailDestination(
      icon: Icon(LucideIcons.calendarCheck),
      selectedIcon: Icon(LucideIcons.calendarCheck),
      label: Text('Hôm nay'),
    ),
    NavigationRailDestination(
      icon: Icon(LucideIcons.pill),
      selectedIcon: Icon(LucideIcons.pill),
      label: Text('Tủ thuốc'),
    ),
    NavigationRailDestination(
      icon: Icon(LucideIcons.moon),
      selectedIcon: Icon(LucideIcons.moon),
      label: Text('Ngủ & Ăn'),
    ),
    NavigationRailDestination(
      icon: Icon(LucideIcons.chartPie),
      selectedIcon: Icon(LucideIcons.chartPie),
      label: Text('Báo cáo'),
    ),
    NavigationRailDestination(
      icon: Icon(LucideIcons.settings),
      selectedIcon: Icon(LucideIcons.settings),
      label: Text('Cài đặt'),
    ),
  ];

  static const _fullBarDestinations = [
    NavigationDestination(
      icon: Icon(LucideIcons.calendarCheck),
      selectedIcon: Icon(LucideIcons.calendarCheck),
      label: 'Hôm nay',
    ),
    NavigationDestination(
      icon: Icon(LucideIcons.pill),
      selectedIcon: Icon(LucideIcons.pill),
      label: 'Tủ thuốc',
    ),
    NavigationDestination(
      icon: Icon(LucideIcons.moon),
      selectedIcon: Icon(LucideIcons.moon),
      label: 'Ngủ & Ăn',
    ),
    NavigationDestination(
      icon: Icon(LucideIcons.chartPie),
      selectedIcon: Icon(LucideIcons.chartPie),
      label: 'Báo cáo',
    ),
    NavigationDestination(
      icon: Icon(LucideIcons.settings),
      selectedIcon: Icon(LucideIcons.settings),
      label: 'Cài đặt',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final railDestinations =
        isMedsOnly ? _medsRailDestinations : _fullRailDestinations;
    final barDestinations =
        isMedsOnly ? _medsBarDestinations : _fullBarDestinations;

    return LayoutBuilder(
      builder: (context, constraints) {
        final useRail = constraints.maxWidth >= 720;
        if (useRail) {
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  minWidth: 92,
                  selectedIndex: navigationShell.currentIndex,
                  onDestinationSelected: _onSelect,
                  labelType: NavigationRailLabelType.all,
                  destinations: railDestinations,
                ),
                const VerticalDivider(width: 1),
                Expanded(child: navigationShell),
              ],
            ),
          );
        }

        return Scaffold(
          body: navigationShell,
          bottomNavigationBar: NavigationBar(
            selectedIndex: navigationShell.currentIndex,
            onDestinationSelected: _onSelect,
            destinations: barDestinations,
          ),
        );
      },
    );
  }
}
