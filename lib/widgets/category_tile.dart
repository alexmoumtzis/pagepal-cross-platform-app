import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';


class CategoryTile extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  final IconData? icon;
  final String? svgPath;
  final VoidCallback? onTap;

  const CategoryTile({
    super.key,
    required this.label,
    required this.count,
    required this.color,
    this.icon,
    this.svgPath,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      mouseCursor: onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Ink(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(18),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (svgPath != null)
                  SvgPicture.asset(
                    svgPath!,
                    width: 32,
                    colorFilter: const ColorFilter.mode(
                      Colors.white,
                      BlendMode.srcIn,
                    ),
                  )
                else if (icon != null)
                  Icon(icon!, size: 32, color: Colors.white),
                const Spacer(),
                Text(
                  count.toString(),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              label,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

