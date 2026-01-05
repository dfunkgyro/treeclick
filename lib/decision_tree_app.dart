// File: enhanced_decision_tree_app.dart
import 'package:flutter/material.dart';
import 'dart:math';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:confetti/confetti.dart';
import 'app_layouts.dart';
import 'app_themes.dart';
import 'decision_tree_ai.dart';
import 'decision_tree_engine.dart';
import 'decision_tree_ui.dart';

class EnhancedDecisionTreeApp extends StatefulWidget {
  const EnhancedDecisionTreeApp({super.key});

  @override
  State<EnhancedDecisionTreeApp> createState() =>
      _EnhancedDecisionTreeAppState();
}

class _EnhancedDecisionTreeAppState extends State<EnhancedDecisionTreeApp>
    with SingleTickerProviderStateMixin {
  late EnhancedDecisionTreeEngine _engine;
  late EnhancedDecisionTreeAI _aiEngine;
  late ConfettiController _confettiController;
  late AnimationController _animationController;

  ThemeData _currentTheme = AppThemes.futuristicDark;
  LayoutStyle _currentLayout = LayoutStyle.lumen;
  int _currentThemeIndex = 0;

  @override
  void initState() {
    super.initState();
    _engine = EnhancedDecisionTreeEngine();
    _aiEngine = EnhancedDecisionTreeAI();
    _confettiController =
        ConfettiController(duration: const Duration(seconds: 3));
    _animationController = AnimationController(vsync: this);
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    await _engine.loadTreeFromAssets(EnhancedDecisionTreeEngine.treeclickAsset);
    _aiEngine.analyzeTree(_engine.intentsMap);
    setState(() {});
  }

  void _switchTheme() {
    setState(() {
      _currentThemeIndex =
          (_currentThemeIndex + 1) % AppThemes.allThemes.length;
      _currentTheme = AppThemes.allThemes[_currentThemeIndex];
    });
  }

  void _switchLayout() {
    setState(() {
      final random = Random();
      _currentLayout = LayoutStyle.values[random.nextInt(LayoutStyle.values.length)];
    });
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _engine),
        Provider.value(value: _aiEngine),
      ],
      child: MaterialApp(
        title: 'Enhanced Decision Tree AI',
        theme: _currentTheme,
        home: Scaffold(
          body: Stack(
            children: [
              _buildMainContent(),
              ConfettiWidget(
                confettiController: _confettiController,
                blastDirectionality: BlastDirectionality.explosive,
                shouldLoop: false,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMainContent() {
    return Consumer<EnhancedDecisionTreeEngine>(
      builder: (context, engine, child) {
        return EnhancedDecisionTreeUI(
          theme: _currentTheme,
          layoutStyle: _currentLayout,
          onThemeChange: _switchTheme,
          onLayoutChange: _switchLayout,
          confettiController: _confettiController,
        );
      },
    );
  }

  @override
  void dispose() {
    _confettiController.dispose();
    _animationController.dispose();
    super.dispose();
  }
}
