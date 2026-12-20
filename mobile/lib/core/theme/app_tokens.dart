import 'package:flutter/widgets.dart';

abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double heroTop = 24;
  static const double heroTopCompact = 16;
  static const double panelTop = 20;
  static const double panelTopCompact = 16;

  static const EdgeInsets pageHorizontal = EdgeInsets.symmetric(horizontal: lg);
  static const EdgeInsets actionPanel = EdgeInsets.all(md);
}

abstract final class AppRadii {
  static const BorderRadius duration = BorderRadius.all(Radius.circular(6));
  static const BorderRadius badge = BorderRadius.all(Radius.circular(8));
  static const BorderRadius thumbnail = BorderRadius.all(Radius.circular(10));
  static const BorderRadius navIndicator = BorderRadius.all(Radius.circular(12));
  static const BorderRadius button = BorderRadius.all(Radius.circular(14));
  static const BorderRadius input = BorderRadius.all(Radius.circular(14));
  static const BorderRadius card = BorderRadius.all(Radius.circular(16));
  static const BorderRadius actionPanel = BorderRadius.all(Radius.circular(18));
  static const BorderRadius pill = BorderRadius.all(Radius.circular(999));
  static const BorderRadius navigation = BorderRadius.zero;
}

abstract final class AppDurations {
  static const Duration short = Duration(milliseconds: 160);
  static const Duration medium = Duration(milliseconds: 220);
}

abstract final class AppSizes {
  static const double touchTarget = 44;
  static const double buttonLg = 52;
  static const double buttonMd = 44;
  static const double buttonSm = 36;
  static const double primaryButtonHeight = 52;
  static const double navigationHeight = 58;
  static const double heroIconContainer = 96;
  static const double heroIcon = 44;
  static const double mediaPlaceholderIcon = 28;
  static const double compactCoverWidth = 84;
  static const double compactCoverHeight = 60;
  static const double compactThumbnailWidth = 140;
  static const double contentMaxWidth = 560;
  static const double actionPanelMaxWidth = 520;
}
