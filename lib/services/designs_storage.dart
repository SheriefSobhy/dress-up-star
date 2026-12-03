import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/design.dart';

/// Saves "My Designs" (her own dresses) on the device. They belong to the
/// player, not to one doll: every doll can wear every design.
class DesignsStorage {
  static const storageKey = 'my_designs';

  Future<List<DressDesign>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(storageKey) ?? const <String>[];
    final designs = <DressDesign>[];
    for (final entry in raw) {
      try {
        final design = DressDesign.fromJson(jsonDecode(entry));
        if (design != null) designs.add(design);
      } catch (_) {
        // Skip a broken entry instead of losing all designs.
      }
    }
    return designs.take(maxDesigns).toList();
  }

  /// Adds a new design at the front, or replaces the one with the same id.
  /// Returns the new list (null when a new design does not fit: 12 is full).
  Future<List<DressDesign>?> save(DressDesign design) async {
    final designs = await load();
    final at = designs.indexWhere((d) => d.id == design.id);
    if (at >= 0) {
      designs[at] = design;
    } else {
      if (designs.length >= maxDesigns) return null;
      designs.insert(0, design);
    }
    await _write(designs);
    return designs;
  }

  Future<List<DressDesign>> remove(String id) async {
    final designs = await load()
      ..removeWhere((d) => d.id == id);
    await _write(designs);
    return designs;
  }

  Future<void> _write(List<DressDesign> designs) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(storageKey, [
      for (final d in designs) jsonEncode(d.toJson()),
    ]);
  }
}

/// A new id for a design.
String newDesignId() => 'd${DateTime.now().microsecondsSinceEpoch}';
