import 'package:flutter/material.dart';

class LoadingOverlay extends StatelessWidget {
  const LoadingOverlay({super.key});

  static const _overlayColor = Color(0x88000000);
  static const _primaryColor = Color(0xFF4FC3F7);

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: ColoredBox(
        color: _overlayColor,
        child: const Center(
          child: CircularProgressIndicator(
            color: _primaryColor,
          ),
        ),
      ),
    );
  }

  /// Wraps [child] in a Stack and conditionally shows the loading overlay.
  static Widget wrap({
    required Widget child,
    required bool isLoading,
  }) {
    return Stack(
      children: [
        child,
        if (isLoading) const LoadingOverlay(),
      ],
    );
  }
}
