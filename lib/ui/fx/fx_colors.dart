// lib/ui/fx/fx_colors.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Палитраи RAVSHAN 2.0 (Liquid Glass + Titanium + Holographic).
class Fx {
  static const deepSpace = Color(0xff020817);
  static const midnight = Color(0xff06152B);
  static const sapphire = Color(0xff0047AB);
  static const electric = Color(0xff007AFF);
  static const cyan = Color(0xff00E5FF);
  static const crystal = Color(0xffF5FAFF);
  static const titanium = Color(0xffA8B8CC);
  static const emerald = Color(0xff00E6A8);
  static const purple = Color(0xff925CFF);
  static const gold = Color(0xffFFD166);
  static const pink = Color(0xffFF7AB6);
  static const sky = Color(0xff4DA3FF);
}

/// Танзими «Камтар ҳаракат» дар худи барнома (Профил → Танзимот).
class FxPrefs {
  static const _key = 'reduce_motion';
  static bool reduceMotion = false;

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    reduceMotion = prefs.getBool(_key) ?? false;
  }

  static Future<void> setReduceMotion(bool value) async {
    reduceMotion = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, value);
  }
}

/// Аниматсияҳо хомӯш, агар дар барнома ё дар система «камтар ҳаракат» фаъол бошад.
bool reduceMotion(BuildContext context) =>
    FxPrefs.reduceMotion ||
    (MediaQuery.maybeDisableAnimationsOf(context) ?? false);
