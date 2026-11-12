import 'package:flutter/material.dart';

/// Permite pull-to-refresh sobre estados vazios/erro.
class RolavelVazio extends StatelessWidget {
  const RolavelVazio({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, c) => SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: SizedBox(height: c.maxHeight, child: child),
    ),
  );
}
