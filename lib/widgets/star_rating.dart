import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Row of 3 stars, filled up to [stars].
class StarRating extends StatelessWidget {
  final int stars;
  final double size;

  const StarRating({super.key, required this.stars, this.size = 28});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (i) {
        final filled = i < stars;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Icon(
            filled ? Icons.star_rounded : Icons.star_outline_rounded,
            color: AppColors.saffronDeep,
            size: size,
          ),
        );
      }),
    );
  }
}
