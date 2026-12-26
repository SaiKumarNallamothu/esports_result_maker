import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'data/hive_service.dart';
import 'data/ad_service.dart';
import 'data/pro_service.dart';
import 'viewmodels/tournament_viewmodel.dart';
import 'views/home_screen.dart';
import 'theme/theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Force portrait mode only
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  LicenseRegistry.addLicense(_fontLicenses);
  await HiveService.init();
  final pro = ProService()..keepChecking();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => TournamentViewModel()..loadTournaments()),
        ChangeNotifierProvider.value(value: pro),
      ],
      child: const EsportsResultMakerApp(),
    ),
  );

  // Runs behind the first screen. Pro is checked first, so someone who just
  // reinstalled doesn't get ads they paid to remove.
  unawaited(
    pro.start().timeout(const Duration(seconds: 5), onTimeout: () {}).whenComplete(AdService.init),
  );
}

Stream<LicenseEntry> _fontLicenses() async* {
  const fonts = {
    'Barlow': 'barlow',
    'Barlow Condensed': 'barlowcondensed',
    'Bebas Neue': 'bebasneue',
    'Anton': 'anton',
    'Black Ops One': 'blackopsone',
    'Press Start 2P': 'pressstart2p',
    'Chakra Petch': 'chakrapetch',
  };
  for (final font in fonts.entries) {
    final text = await rootBundle.loadString('assets/fonts/licenses/OFL-${font.value}.txt');
    yield LicenseEntryWithLineBreaks([font.key], text);
  }
}

class EsportsResultMakerApp extends StatelessWidget {
  const EsportsResultMakerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Esports Result Maker',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: const HomeScreen(),
    );
  }
}
