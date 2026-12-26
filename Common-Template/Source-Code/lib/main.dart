import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app/app_shell.dart';
import 'app/theme.dart';
import 'state/alert_controller.dart';
import 'state/explore_controller.dart';
import 'state/review_controller.dart';
import 'state/settings_controller.dart';
import 'state/trip_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AccessTripApp());
}

class AccessTripApp extends StatefulWidget {
  const AccessTripApp({super.key});

  @override
  State<AccessTripApp> createState() => _AccessTripAppState();
}

class _AccessTripAppState extends State<AccessTripApp> {
  late final SettingsController _settingsController;
  late final ExploreController _exploreController;
  late final TripController _tripController;
  late final ReviewController _reviewController;
  late final AlertController _alertController;

  @override
  void initState() {
    super.initState();
    _settingsController = SettingsController();
    _exploreController = ExploreController();
    _tripController = TripController();
    _reviewController = ReviewController();
    _alertController = AlertController();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await _settingsController.load();
    await Future.wait([
      _exploreController.loadPlaces(_settingsController.profile),
      _tripController.loadAll(),
      _reviewController.loadReviews(),
      _alertController.loadAlerts(),
    ]);
  }

  @override
  void dispose() {
    _settingsController.dispose();
    _exploreController.dispose();
    _tripController.dispose();
    _reviewController.dispose();
    _alertController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _settingsController),
        ChangeNotifierProvider.value(value: _exploreController),
        ChangeNotifierProvider.value(value: _tripController),
        ChangeNotifierProvider.value(value: _reviewController),
        ChangeNotifierProvider.value(value: _alertController),
      ],
      child: Consumer<SettingsController>(
        builder: (context, settings, _) {
          final hc = settings.display.highContrast;
          final reduced = settings.display.reducedMotion;
          final userScale = settings.display.textScale;

          return MaterialApp(
            title: 'AccessTrip',
            debugShowCheckedModeBanner: false,
            themeMode: settings.themeMode,
            theme: AccessTripTheme.buildLight(highContrast: hc),
            darkTheme: AccessTripTheme.buildDark(highContrast: hc),
            themeAnimationDuration:
                reduced ? Duration.zero : const Duration(milliseconds: 200),
            builder: (context, child) {
              final mq = MediaQuery.of(context);
              // Respect OS font scaling and combine with optional in-app scale boost.
              final effectiveFactor =
                  (mq.textScaler.scale(1.0) * userScale).clamp(1.0, 2.5);
              return MediaQuery(
                data: mq.copyWith(
                  textScaler: TextScaler.linear(effectiveFactor),
                  disableAnimations: mq.disableAnimations || reduced,
                ),
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: const AppShell(),
          );
        },
      ),
    );
  }
}
