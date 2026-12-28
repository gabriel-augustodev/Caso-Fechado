import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'models.dart';

/// Persiste perfis de jogadores localmente para reutilização entre partidas.
class PlayerLibrary {
  List<PlayerProfile> profiles = [];
  bool _loaded = false;

  Future<File?> _file() async {
    if (kIsWeb || Platform.environment.containsKey('FLUTTER_TEST')) return null;
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/player_library.json');
  }

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final f = await _file();
      if (f == null || !await f.exists()) return;
      final list = jsonDecode(await f.readAsString()) as List<dynamic>;
      profiles = [
        for (final item in list)
          PlayerProfile(
            item['name'] as String,
            emoji: item['emoji'] as String?,
            colorValue: item['colorValue'] as int?,
            photoPath: item['photoPath'] as String?,
          ),
      ];
    } catch (_) {}
  }

  Future<void> save() async {
    try {
      final f = await _file();
      if (f == null) return;
      final data = [
        for (final p in profiles)
          {
            'name': p.name,
            'emoji': p.emoji,
            'colorValue': p.colorValue,
            'photoPath': p.photoPath,
          },
      ];
      await f.writeAsString(jsonEncode(data));
    } catch (_) {}
  }
}
