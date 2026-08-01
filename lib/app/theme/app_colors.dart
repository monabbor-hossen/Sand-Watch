import 'package:flutter/material.dart';

/// Central color palette for Smart Hourglass.
///
/// All colors match the product specification exactly.
/// Use these constants everywhere; never hard-code hex values in widgets.
abstract final class AppColors {
  // ── Background family ────────────────────────────────────────────────────
  static const background = Color(0xFF070B14);
  static const backgroundMid = Color(0xFF0B1220);
  static const backgroundCard = Color(0xFF11172A);
  static const backgroundElevated = Color(0xFF151C30);

  // ── Glass surfaces ───────────────────────────────────────────────────────
  /// Subtle glass — use for cards on the main background.
  static const glassSurface1 = Color(0x13FFFFFF); // rgba(255,255,255,0.075)
  /// Standard glass — use for interactive cards.
  static const glassSurface2 = Color(0x1AFFFFFF); // rgba(255,255,255,0.105)
  /// Elevated glass — use for modals and selected items.
  static const glassSurface3 = Color(0x24FFFFFF); // rgba(255,255,255,0.14)

  // ── Glass borders ────────────────────────────────────────────────────────
  static const glassBorder = Color(0x1AFFFFFF);
  static const glassBorderStrong = Color(0x33FFFFFF);

  // ── Primary brand accent — warm sand gold ────────────────────────────────
  static const primary = Color(0xFFF2B84B);
  static const primaryDim = Color(0xFFD4962A);
  static const primaryGlow = Color(0x33F2B84B); // 20% alpha glow

  // ── Secondary accents ────────────────────────────────────────────────────
  static const cyan = Color(0xFF39D9F9);
  static const cyanGlow = Color(0x3339D9F9);
  static const premiumBlue = Color(0xFF4D7CFE);
  static const premiumBlueGlow = Color(0x334D7CFE);
  static const royalViolet = Color(0xFF8B6CFF);
  static const royalVioletGlow = Color(0x338B6CFF);

  // ── Text ─────────────────────────────────────────────────────────────────
  static const textPrimary = Color(0xFFF7F9FC);
  static const textSecondary = Color(0xFFB8C1D1);
  static const textMuted = Color(0xFF7D899D);

  // ── Status ───────────────────────────────────────────────────────────────
  static const statusOnline = Color(0xFF34D399);
  static const statusRunning = Color(0xFF39D9F9);
  static const statusPaused = Color(0xFFF2B84B);
  static const statusError = Color(0xFFFB7185);
  static const statusOffline = Color(0xFF667085);

  // ── Connection transport colors ──────────────────────────────────────────
  static const cloud = Color(0xFF39D9F9);
  static const bluetooth = Color(0xFF4D7CFE);
  static const homeWifi = Color(0xFF34D399);
  static const hotspot = Color(0xFF8B6CFF);

  // ── Semantic aliases (used by theme) ─────────────────────────────────────
  static const surface = backgroundCard;
  static const error = statusError;
  static const success = statusOnline;
}
