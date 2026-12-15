// Smoke tests for the CouponSeller design tokens.
//
// These replace the default Flutter counter boilerplate, which never matched
// this app. They guard the shared theme tokens that screens depend on.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:coupon_seller/core/constants/app_colors.dart';
import 'package:coupon_seller/core/constants/app_spacing.dart';

void main() {
  group('AppColors', () {
    test('exposes the core palette', () {
      expect(AppColors.primary, const Color(0xFF003461));
      expect(AppColors.secondary, const Color(0xFF1B6D24));
      expect(AppColors.surface, const Color(0xFFF9F9FF));
      expect(AppColors.onSurface, const Color(0xFF191C20));
    });

    test('exposes outline and black tokens used by screens', () {
      expect(AppColors.outline, isA<Color>());
      expect(AppColors.outlineVariant, isA<Color>());
      expect(AppColors.black, const Color(0xFF000000));
    });
  });

  group('AppSpacing', () {
    test('spacing scale is ordered', () {
      expect(AppSpacing.xs, lessThan(AppSpacing.sm));
      expect(AppSpacing.sm, lessThan(AppSpacing.md));
      expect(AppSpacing.md, lessThan(AppSpacing.lg));
      expect(AppSpacing.lg, lessThan(AppSpacing.xl));
      expect(AppSpacing.xl, lessThan(AppSpacing.xxl));
      expect(AppSpacing.xxl, lessThan(AppSpacing.xxxl));
    });
  });
}
