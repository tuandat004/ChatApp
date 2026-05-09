import 'package:flutter/material.dart';
import '../constants/color_constants.dart';

/// Reusable TextStyles pulled from the design system.
/// WHY: keeping styles here prevents duplication and drift across screens.
class AppTextStyles {
  AppTextStyles._();

  static const TextStyle heading1 = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 28,
    fontWeight: FontWeight.bold,
    letterSpacing: -0.5,
  );

  static const TextStyle heading2 = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 22,
    fontWeight: FontWeight.bold,
  );

  static const TextStyle subtitle = TextStyle(
    color: AppColors.textSecondary,
    fontSize: 14,
    fontWeight: FontWeight.w400,
  );

  static const TextStyle body = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 14,
    fontWeight: FontWeight.w400,
  );

  static const TextStyle bodySmall = TextStyle(
    color: AppColors.textSecondary,
    fontSize: 12,
  );

  static const TextStyle caption = TextStyle(
    color: AppColors.textHint,
    fontSize: 11,
  );

  static const TextStyle messageSent = TextStyle(
    color: Colors.white,
    fontSize: 14,
    height: 1.4,
  );

  static const TextStyle messageReceived = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 14,
    height: 1.4,
  );

  static const TextStyle timestamp = TextStyle(
    color: AppColors.textHint,
    fontSize: 10,
  );
}
