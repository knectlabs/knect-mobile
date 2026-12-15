import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// All 36 exact duotone SVG icons exported from Knect.html `duoIcons`.
enum KnectDuoIconName {
  treePalm('duo_tree_palm'),
  scanFace('duo_scan_face'),
  timer('duo_timer'),
  filePenLine('duo_file_pen_line'),
  history('duo_history'),
  clipboardList('duo_clipboard_list'),
  wallet('duo_wallet'),
  receiptText('duo_receipt_text'),
  target('duo_target'),
  messageSquareText('duo_message_square_text'),
  folder('duo_folder'),
  megaphone('duo_megaphone'),
  layoutGrid('duo_layout_grid'),
  mapPin('duo_map_pin'),
  mapPinOff('duo_map_pin_off'),
  logIn('duo_log_in'),
  logOut('duo_log_out'),
  mail('duo_mail'),
  check('duo_check'),
  clock('duo_clock'),
  star('duo_star'),
  fileText('duo_file_text'),
  user('duo_user'),
  briefcaseBusiness('duo_briefcase_business'),
  shieldPlus('duo_shield_plus'),
  lockKeyhole('duo_lock_keyhole'),
  camera('duo_camera'),
  calendarDays('duo_calendar_days'),
  car('duo_car'),
  utensils('duo_utensils'),
  heartPulse('duo_heart_pulse'),
  packageBox('duo_package'),
  users('duo_users'),
  building('duo_building'),
  flag('duo_flag');

  const KnectDuoIconName(this.assetBase);
  final String assetBase;
  String get assetPath => 'assets/icons/$assetBase.svg';
}

/// Renders an exact duotone SVG icon from Knect.html without any colored
/// background box (matching `.box { background: transparent !important }`).
class KnectDuoIcon extends StatelessWidget {
  const KnectDuoIcon(
    this.icon, {
    this.size = 34,
    super.key,
  });

  final KnectDuoIconName icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      icon.assetPath,
      width: size,
      height: size,
      excludeFromSemantics: true,
    );
  }
}

/// Bottom navigation bar custom SVG icons exported from Knect.html `navCustom`.
enum KnectNavIconName {
  home('nav_home'),
  people('nav_people'),
  requests('nav_requests'),
  inbox('nav_inbox'),
  account('nav_account');

  const KnectNavIconName(this.assetBase);
  final String assetBase;

  String assetPath({required bool selected}) =>
      'assets/icons/${assetBase}_${selected ? 'on' : 'off'}.svg';
}

class KnectNavIcon extends StatelessWidget {
  const KnectNavIcon(
    this.icon, {
    required this.selected,
    this.size = 22,
    super.key,
  });

  final KnectNavIconName icon;
  final bool selected;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      icon.assetPath(selected: selected),
      width: size,
      height: size,
      excludeFromSemantics: true,
    );
  }
}
