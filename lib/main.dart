import 'package:flutter/material.dart';
import 'data.dart';
import 'screens.dart';

const forest = Color(0xFF354B3B), ivory = Color(0xFFF4F0E8), sand = Color(0xFFD6B99B), terracotta = Color(0xFFC77C61);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await store.load();
  runApp(MaterialApp(
    title: 'PawHaven',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: forest, primary: forest, secondary: terracotta, surface: ivory),
      scaffoldBackgroundColor: ivory,
      filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52))),
    ),
    home: ListenableBuilder(listenable: store, builder: (_, __) => store.onboarded ? const Shell() : const Onboarding()),
  ));
}
