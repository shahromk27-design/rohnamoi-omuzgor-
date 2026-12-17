// lib/content/favorites.dart
import 'package:shared_preferences/shared_preferences.dart';

/// Намунаҳои дӯстдошта (⭐) — дар ҳамин компютер/браузер нигоҳ дошта мешаванд.
class Favorites {
  Favorites._(this._preferences, this.keys);

  static const _storageKey = 'favorite_templates';
  final SharedPreferences _preferences;
  final Set<String> keys;

  static Future<Favorites> load() async {
    final preferences = await SharedPreferences.getInstance();
    final saved = preferences.getStringList(_storageKey) ?? const [];
    return Favorites._(preferences, saved.toSet());
  }

  bool contains(String key) => keys.contains(key);

  /// Илова ё хориҷ мекунад ва фавран нигоҳ медорад.
  Future<void> toggle(String key) async {
    if (!keys.remove(key)) keys.add(key);
    await _preferences.setStringList(_storageKey, keys.toList());
  }
}
