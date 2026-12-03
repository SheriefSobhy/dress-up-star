import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import 'big_round_button.dart';

/// The main screen's "Design" button: a dress with a pencil. Pictures only.
class DesignButton extends StatelessWidget {
  const DesignButton({super.key, required this.size, required this.onTap});

  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: AppStrings.of(context).design,
      child: Pressable(
        onTap: onTap,
        builder: (pressed) => SizedBox.square(
          dimension: size,
          child: GlossyCircle(
            color: const Color(0xFFFF6FA5),
            size: size,
            pressed: pressed,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(
                  Icons.checkroom_rounded,
                  color: Colors.white,
                  size: size * 0.56,
                  shadows: const [
                    Shadow(color: Color(0x55000000), blurRadius: 3),
                  ],
                ),
                Positioned(
                  right: size * 0.1,
                  bottom: size * 0.08,
                  child: Container(
                    padding: EdgeInsets.all(size * 0.05),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.edit_rounded,
                      color: const Color(0xFFFFA63D),
                      size: size * 0.24,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
