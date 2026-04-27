import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'screens/zone_detail_screen.dart';

class KavachApp extends StatelessWidget {
  const KavachApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kavach',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: Colors.black,
        colorScheme: ColorScheme.dark(
          primary: const Color(0xFF1D9E75),
        ),
      ),
      initialRoute: '/',
      routes: {
        '/': (_) => const HomeScreen(),
        '/zone-detail': (_) => const ZoneDetailScreen(),
      },
    );
  }
}
