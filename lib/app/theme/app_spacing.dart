import 'package:flutter/widgets.dart';

/// Corner radii from the design system (pills and circles stay round).
abstract final class AppRadius {
  static const double sm = 4;
  static const double md = 8; // controls, buttons
  static const double lg = 12; // cards
  static const double xl = 16; // sheets
}

/// Spacing scale from the design system.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  /// Horizontal page padding of every screen (Figma frames use 20).
  static const double page = 20;
}

/// Minimum touch target (Fitts' law; Material and the design use 48 dp).
const double kTouchTarget = 48;

/// Bottom system insets up to this height are a gesture-navigation handle
/// (Android about 16-24 dp, iOS 34 dp). Android's three-button bar is 48 dp.
const double kGestureNavMaxInset = 40;

/// Bottom padding for a scrolling page that has no bottom nav bar.
///
/// An explicit `ListView.padding` drops the system inset, so with Android's
/// three-button navigation the last item sits under the buttons. This adds
/// the button bar's height to [base]. Gesture navigation keeps [base] only,
/// so those phones look as before.
double pageBottomPadding(BuildContext context, [double base = AppSpacing.lg]) {
  final system = MediaQuery.viewPaddingOf(context).bottom;
  return base + (system > kGestureNavMaxInset ? system : 0);
}
