/// Border-radius tokens for Smart Hourglass.
///
/// Match the product specification: rounded 20–24 px cards.
abstract final class AppRadius {
  /// 6 dp — small chips, badges, tight buttons.
  static const double small = 6;

  /// 12 dp — input fields, secondary buttons, inner card sections.
  static const double medium = 12;

  /// 20 dp — primary cards, bottom sheets.
  static const double large = 20;

  /// 24 dp — featured cards, modal surfaces.
  static const double xl = 24;

  /// 32 dp — pill buttons, circular indicators.
  static const double pill = 32;

  /// 100 dp — fully rounded (circle-like) elements.
  static const double full = 100;
}
