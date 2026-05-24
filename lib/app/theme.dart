import 'package:flutter/cupertino.dart';

CupertinoThemeData buildTheme() {
  return const CupertinoThemeData(
    brightness: Brightness.light,
    primaryColor: CupertinoColors.activeBlue,
    scaffoldBackgroundColor: CupertinoColors.systemGroupedBackground,
    textTheme: CupertinoTextThemeData(
      primaryColor: CupertinoColors.label,
    ),
  );
}

const flameColor = CupertinoColors.systemOrange;
const loggedColor = CupertinoColors.activeGreen;
const missedColor = CupertinoColors.systemRed;
const notRequiredColor = CupertinoColors.systemGrey4;
