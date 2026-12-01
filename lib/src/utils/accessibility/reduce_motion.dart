import 'package:flutter/widgets.dart';

/// Animations off: Android and web set [MediaQuery.disableAnimations],
/// iOS "Reduce Motion" sets only `reduceMotion`.
bool reduceMotionOf(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context) ||
    View.of(context).platformDispatcher.accessibilityFeatures.reduceMotion;
