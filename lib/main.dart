import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'core/theme/reel_themes.dart';
import 'services/catalog_service.dart';
import 'services/hybrid_audio_service.dart';
import 'services/progress_service.dart';
import 'services/subscription_service.dart';
import 'ui/navigation/main_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Android 16 mandatory edge-to-edge system chrome setup.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  await Hive.initFlutter();

  final catalogService = CatalogService();
  final progressService = ProgressService();
  final subscriptionService = SubscriptionService();
  final audioService = HybridAudioService(catalogService);

  await Future.wait([
    catalogService.init(),
    progressService.init(),
    subscriptionService.init(),
  ]);

  await audioService.init(initialSpeed: progressService.preferredSpeed);

  runApp(
    GitaShlokaReelsApp(
      catalogService: catalogService,
      audioService: audioService,
      subscriptionService: subscriptionService,
      progressService: progressService,
    ),
  );
}

class GitaShlokaReelsApp extends StatelessWidget {
  final CatalogService catalogService;
  final HybridAudioService audioService;
  final SubscriptionService subscriptionService;
  final ProgressService progressService;

  const GitaShlokaReelsApp({
    super.key,
    required this.catalogService,
    required this.audioService,
    required this.subscriptionService,
    required this.progressService,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gita Shloka Reels',
      debugShowCheckedModeBanner: false,
      theme: ReelThemes.buildAppTheme(),
      home: MainShell(
        catalogService: catalogService,
        audioService: audioService,
        subscriptionService: subscriptionService,
        progressService: progressService,
      ),
    );
  }
}
