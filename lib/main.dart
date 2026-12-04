// lib/main.dart
import 'package:flutter/material.dart';
import 'screens.dart';

void main() {
  runApp(const PokerDealerApp());
}

class PokerDealerApp extends StatelessWidget {
  const PokerDealerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Poker Dealer',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: const HomeScreen(),
    );
  }
}