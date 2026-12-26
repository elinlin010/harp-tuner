import 'package:flutter/widgets.dart';

/// Whether the window is wider than tall: a phone or tablet on its side.
bool isSideways(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  return size.width > size.height;
}

/// Whether the window is sideways and also short: a phone on its side, or a
/// tablet window that small. There the classic layout puts its controls beside
/// the gauge, and dialogs and the settings sheet use what height there is. An
/// iPad on its side has room for the upright arrangements.
bool isShortAndSideways(BuildContext context) =>
    isSideways(context) && MediaQuery.sizeOf(context).height < 600;
