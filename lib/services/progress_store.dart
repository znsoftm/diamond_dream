import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Persistent player progress: stars per level and unlocked level count.
class ProgressStore extends ChangeNotifier {
  static final ProgressStore instance = ProgressStore._();

  ProgressStore._();

  final Map<int, int> _stars = <int, int>{};
  int _unlocked = 1;
  String _backdrop = 'violet';
  bool _loaded = false;
  bool _persistent = true;

  bool get loaded => _loaded;

  int starsOf(int id) => _stars[id] ?? 0;

  int get totalStars => _stars.values.fold(0, (a, b) => a + b);

  int get unlocked => _unlocked;

  /// Chosen backdrop skin id (see BackdropStyles).
  String get backdropId => _backdrop;

  Future<File> _file() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/progress.json');
  }

  Future<void> load() async {
    if (_loaded) return;
    try {
      final f = await _file();
      if (await f.exists()) {
        final raw = jsonDecode(await f.readAsString());
        final stars = (raw['stars'] as Map?) ?? const {};
        stars.forEach((k, v) {
          _stars[int.parse(k.toString())] = int.tryParse(v.toString()) ?? 0;
        });
        _unlocked = (raw['unlocked'] as num?)?.toInt() ?? 1;
        final bd = raw['backdrop'];
        if (bd is String && bd.isNotEmpty) _backdrop = bd;
      }
    } catch (e) {
      // Storage unavailable (e.g. tests): keep an in-memory session.
      _persistent = false;
      debugPrint('progress load failed: $e');
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> recordResult(int levelId, int stars) async {
    final prev = _stars[levelId] ?? 0;
    if (stars > prev) _stars[levelId] = stars;
    if (levelId + 1 > _unlocked) _unlocked = levelId + 1;
    notifyListeners();
    await _save();
  }

  Future<void> setBackdropId(String id) async {
    if (_backdrop == id) return;
    _backdrop = id;
    notifyListeners();
    await _save();
  }

  Future<void> _save() async {
    if (!_persistent) return;
    try {
      final f = await _file();
      final map = <String, dynamic>{
        'stars': _stars.map((k, v) => MapEntry(k.toString(), v)),
        'unlocked': _unlocked,
        'backdrop': _backdrop,
      };
      await f.writeAsString(jsonEncode(map));
    } catch (e) {
      debugPrint('progress save failed: $e');
    }
  }

  @visibleForTesting
  void reset() {
    _stars.clear();
    _unlocked = 1;
    _backdrop = 'violet';
    notifyListeners();
  }
}
