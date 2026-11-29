import 'package:flutter/material.dart';

class MyBubble extends StatelessWidget {
  final VoidCallback? onTap;
  final IconData? iconData;
  final String text;
  final bool isSelected;

  const MyBubble({
    super.key,
    this.onTap,
    this.iconData,
    required this.text,
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final foregroundColor = isSelected
        ? colorScheme.onPrimary
        : colorScheme.onSurface;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? colorScheme.primary
              : colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: isSelected ? colorScheme.primary : colorScheme.outline,
          ),
        ),
        child: Row(
          mainAxisAlignment: iconData == null
              ? MainAxisAlignment.center
              : MainAxisAlignment.start,
          children: [
            if (iconData != null) ...[
              Icon(iconData, size: 19, color: foregroundColor),
              const SizedBox(width: 10),
            ],
            Text(text, style: TextStyle(fontSize: 15, color: foregroundColor)),
          ],
        ),
      ),
    );
  }
}
