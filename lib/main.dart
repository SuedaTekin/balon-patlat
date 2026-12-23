import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ads.dart';
import 'analytics.dart';
import 'audio.dart';
import 'billing.dart';
import 'cloud/cloud.dart';
import 'home.dart';
import 'progress.dart';
import 'theme.dart';
import 'tutorial.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await Progress.load();
  await Tips.load();
  await Analytics.init();
  await Cloud.init();
  // sesler arka planda yüklenir; açılışı bekletmez
  Sfx.playMusic('menu');
  unawaited(Sfx.init());
  Billing.init();
  Ads.init();
  runApp(const BalonApp());
}

class BalonApp extends StatelessWidget {
  const BalonApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Balon Patlat',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: LP.bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: LP.ruby,
          brightness: Brightness.dark,
        ),
      ),
      home: const HomeShell(),
    );
  }
}
