import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'data.dart';
import 'cloud.dart';
import 'screens.dart';

const forest = Color(0xFF354B3B), ivory = Color(0xFFF4F0E8), sand = Color(0xFFD6B99B), terracotta = Color(0xFFC77C61);

ThemeData theme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme.fromSeed(seedColor: forest, brightness: b, secondary: terracotta, primary: dark ? null : forest, surface: dark ? null : ivory);
  final base = ThemeData(colorScheme: scheme);
  final round = RoundedRectangleBorder(borderRadius: BorderRadius.circular(18));
  return base.copyWith(
    textTheme: GoogleFonts.dmSansTextTheme(base.textTheme),
    cardTheme: CardThemeData(elevation: 0, color: scheme.surfaceContainerHigh, shape: round, margin: const EdgeInsets.symmetric(vertical: 6)),
    inputDecorationTheme: InputDecorationTheme(filled: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52), shape: round)),
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await store.load();
  try {
    await startCloud();
  } catch (e) {
    runApp(MaterialApp(home: Scaffold(body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('Firebase is not set up. See README.md.\n$e'))))));
    return;
  }
  runApp(ListenableBuilder(
    listenable: store,
    builder: (_, __) => MaterialApp(
      title: 'PawHaven',
      debugShowCheckedModeBanner: false,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      themeMode: store.dark ? ThemeMode.dark : ThemeMode.light,
      builder: (_, child) => Directionality(textDirection: store.urdu ? TextDirection.rtl : TextDirection.ltr, child: child!),
      home: const Splash(),
    ),
  ));
}

class Splash extends StatefulWidget {
  const Splash({super.key});
  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> {
  bool done = false;
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1200), () { if (mounted) setState(() => done = true); });
  }

  @override
  Widget build(BuildContext context) {
    if (!done) {
      return Scaffold(
        backgroundColor: ivory,
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Image.asset('assets/images/logo.png', width: 180),
            const SizedBox(height: 16),
            const CircularProgressIndicator(),
            Text('PawHaven', style: GoogleFonts.dmSerifDisplay(fontSize: 40, color: forest)),
          ]),
        ),
      );
    }
    return ListenableBuilder(listenable: store, builder: (_, __) => store.onboarded ? const Shell() : const Onboarding());
  }
}
