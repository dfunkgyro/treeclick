// File: app_layouts.dart
import 'package:flutter/material.dart';

enum LayoutStyle {
  aurora,
  atlas,
  orbit,
  prism,
  forge,
  lumen,
}

class LayoutSystem {
  static String name(LayoutStyle style) {
    switch (style) {
      case LayoutStyle.aurora:
        return 'Aurora';
      case LayoutStyle.atlas:
        return 'Atlas';
      case LayoutStyle.orbit:
        return 'Orbit';
      case LayoutStyle.prism:
        return 'Prism';
      case LayoutStyle.forge:
        return 'Forge';
      case LayoutStyle.lumen:
        return 'Lumen';
    }
  }

  static Widget buildLayout({
    required LayoutStyle style,
    required Widget header,
    required Widget question,
    required Widget actions,
    required Widget details,
    required Widget footer,
  }) {
    switch (style) {
      case LayoutStyle.atlas:
        return _buildAtlas(header, question, actions, details, footer);
      case LayoutStyle.orbit:
        return _buildOrbit(header, question, actions, details, footer);
      case LayoutStyle.prism:
        return _buildPrism(header, question, actions, details, footer);
      case LayoutStyle.forge:
        return _buildForge(header, question, actions, details, footer);
      case LayoutStyle.lumen:
        return _buildLumen(header, question, actions, details, footer);
      case LayoutStyle.aurora:
      default:
        return _buildAurora(header, question, actions, details, footer);
    }
  }

  static Widget _buildAurora(Widget header, Widget question, Widget actions,
      Widget details, Widget footer) {
    return Column(
      children: [
        header,
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Column(
              children: [
                Expanded(child: question),
                const SizedBox(height: 12),
                actions,
                const SizedBox(height: 12),
                details,
              ],
            ),
          ),
        ),
        footer,
      ],
    );
  }

  static Widget _buildAtlas(Widget header, Widget question, Widget actions,
      Widget details, Widget footer) {
    return Column(
      children: [
        header,
        Expanded(
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Expanded(child: question),
                      const SizedBox(height: 12),
                      actions,
                    ],
                  ),
                ),
              ),
              const VerticalDivider(width: 1),
              Expanded(
                flex: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Expanded(child: details),
                      const SizedBox(height: 12),
                      footer,
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static Widget _buildOrbit(Widget header, Widget question, Widget actions,
      Widget details, Widget footer) {
    return Column(
      children: [
        header,
        Expanded(
          child: Stack(
            children: [
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: question,
                ),
              ),
              Positioned(
                right: 20,
                top: 20,
                width: 280,
                child: details,
              ),
              Positioned(
                left: 20,
                right: 20,
                bottom: 20,
                child: actions,
              ),
            ],
          ),
        ),
        footer,
      ],
    );
  }

  static Widget _buildPrism(Widget header, Widget question, Widget actions,
      Widget details, Widget footer) {
    return Column(
      children: [
        header,
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Expanded(child: question),
                      const SizedBox(width: 12),
                      Expanded(child: details),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                actions,
              ],
            ),
          ),
        ),
        footer,
      ],
    );
  }

  static Widget _buildForge(Widget header, Widget question, Widget actions,
      Widget details, Widget footer) {
    return Column(
      children: [
        header,
        Expanded(
          child: Row(
            children: [
              Expanded(
                flex: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: details,
                ),
              ),
              Expanded(
                flex: 3,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Expanded(child: question),
                      const SizedBox(height: 12),
                      actions,
                    ],
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: footer,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static Widget _buildLumen(Widget header, Widget question, Widget actions,
      Widget details, Widget footer) {
    return Column(
      children: [
        header,
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Expanded(
                  child: Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Expanded(child: question),
                          const SizedBox(height: 12),
                          actions,
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 160,
                  child: Row(
                    children: [
                      Expanded(child: details),
                      const SizedBox(width: 12),
                      Expanded(child: footer),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
