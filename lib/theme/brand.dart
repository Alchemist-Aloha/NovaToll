import 'package:material_ui/material_ui.dart';

/// Brand tokens from `reference/nova-toll/DESIGN.md`.
///
/// Navy establishes structure, coral marks the destination and forward
/// actions, and teal supports links and status.
abstract final class Brand {
  static const ink = Color(0xff172b45);
  static const muted = Color(0xff536477);
  static const paper = Color(0xfff3f0e8);
  static const white = Color(0xfffffefa);
  static const line = Color(0xffd7dddf);
  static const controlLine = Color(0xffadb8bf);
  static const coral = Color(0xffbe4a35);
  static const teal = Color(0xff136b6c);
  static const tint = Color(0xffe6efec);
  static const focus = Color(0xffad422f);
  static const tabsSurface = Color(0xffe6e5df);
  static const notice = Color(0xfff6e8d5);
  static const noticeInk = Color(0xff6a4717);

  /// Conventional blue, distinct from every ramp and road color on the map.
  static const location = Color(0xff1a66d9);
  static const unavailable = Color(0xff9aa3ab);

  static const controlRadius = 10.0;
  static const panelRadius = 14.0;
  static const mapRadius = 16.0;

  /// Tabular figures keep amounts from shifting as prices refresh.
  static const tabular = [FontFeature.tabularFigures()];
}

/// Theme-dependent supporting colors that Material's scheme has no role for.
@immutable
class NovaPalette extends ThemeExtension<NovaPalette> {
  const NovaPalette({
    required this.entry,
    required this.onEntry,
    required this.exit,
    required this.onExit,
    required this.notice,
    required this.onNotice,
    required this.status,
  });

  /// Entry A: navy.
  final Color entry;
  final Color onEntry;

  /// Exit B: coral.
  final Color exit;
  final Color onExit;

  /// Warm parchment explanatory notices (not errors).
  final Color notice;
  final Color onNotice;

  /// Teal operator-status accent.
  final Color status;

  static const light = NovaPalette(
    entry: Brand.ink,
    onEntry: Brand.white,
    exit: Brand.coral,
    onExit: Brand.white,
    notice: Brand.notice,
    onNotice: Brand.noticeInk,
    status: Brand.teal,
  );

  static const dark = NovaPalette(
    entry: Color(0xffc9d6e8),
    onEntry: Brand.ink,
    exit: Color(0xfff08a73),
    onExit: Color(0xff3d0e06),
    notice: Color(0xff3a2e1c),
    onNotice: Color(0xfff3dcb8),
    status: Color(0xff7fcfcf),
  );

  static NovaPalette of(BuildContext context) =>
      Theme.of(context).extension<NovaPalette>() ?? light;

  @override
  NovaPalette copyWith({
    Color? entry,
    Color? onEntry,
    Color? exit,
    Color? onExit,
    Color? notice,
    Color? onNotice,
    Color? status,
  }) => NovaPalette(
    entry: entry ?? this.entry,
    onEntry: onEntry ?? this.onEntry,
    exit: exit ?? this.exit,
    onExit: onExit ?? this.onExit,
    notice: notice ?? this.notice,
    onNotice: onNotice ?? this.onNotice,
    status: status ?? this.status,
  );

  @override
  NovaPalette lerp(NovaPalette? other, double t) {
    if (other == null) return this;
    return NovaPalette(
      entry: Color.lerp(entry, other.entry, t)!,
      onEntry: Color.lerp(onEntry, other.onEntry, t)!,
      exit: Color.lerp(exit, other.exit, t)!,
      onExit: Color.lerp(onExit, other.onExit, t)!,
      notice: Color.lerp(notice, other.notice, t)!,
      onNotice: Color.lerp(onNotice, other.onNotice, t)!,
      status: Color.lerp(status, other.status, t)!,
    );
  }
}

/// Manrope amount style with tabular figures (48px on mobile per DESIGN.md).
TextStyle amountStyle(BuildContext context, double size) => TextStyle(
  fontFamily: 'Manrope',
  fontWeight: FontWeight.w700,
  fontSize: size,
  height: 1.15,
  letterSpacing: size * -.04,
  fontFeatures: Brand.tabular,
  color: Theme.of(context).colorScheme.onSurface,
);
