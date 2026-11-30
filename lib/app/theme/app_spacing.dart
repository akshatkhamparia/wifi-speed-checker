import 'package:flutter/widgets.dart';

/// Spacing and radius scale. Use these instead of ad-hoc numbers.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  /// Horizontal page gutter.
  static const double page = 16;

  static const pagePadding = EdgeInsets.symmetric(horizontal: page);
}

abstract final class AppRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double card = 16;
  static const double pill = 999;

  static final cardRadius = BorderRadius.circular(card);
  static final mdRadius = BorderRadius.circular(md);
  static final smRadius = BorderRadius.circular(sm);
}
