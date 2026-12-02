import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Tier 3 Durable RAZ Memory item.
///
/// Bounded, intentional memory stored per-athlete (e.g. communication preference,
/// dominant foot correction, recovery schedule notes). Never dumps raw conversational transcripts.
class RazMemoryItem {
  const RazMemoryItem({
    required this.key,
    required this.value,
    required this.category,
    required this.updatedAt,
  });

  final String key;
  final String value;
  final String category;
  final DateTime updatedAt;

  Map<String, dynamic> toMap() => {
    'key': key,
    'value': value,
    'category': category,
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory RazMemoryItem.fromMap(Map<String, dynamic> map) {
    return RazMemoryItem(
      key: map['key'] as String? ?? '',
      value: map['value'] as String? ?? '',
      category: map['category'] as String? ?? 'general',
      updatedAt: DateTime.tryParse(map['updatedAt'] as String? ?? '') ?? DateTime.now(),
    );
  }
}

/// Interface for the 5-Tier Memory Architecture in RAZ OS.
abstract class RazMemoryStore {
  Future<void> saveDurableMemory(String key, String value, {String category = 'general'});
  Future<String?> getDurableMemory(String key);
  Future<List<RazMemoryItem>> getDurableMemories({String? category});
  Future<void> clearDurableMemory(String key);
}

class InMemoryRazMemoryStore implements RazMemoryStore {
  final Map<String, RazMemoryItem> _items = {};

  @override
  Future<void> saveDurableMemory(String key, String value, {String category = 'general'}) async {
    _items[key] = RazMemoryItem(
      key: key,
      value: value,
      category: category,
      updatedAt: DateTime.now(),
    );
  }

  @override
  Future<String?> getDurableMemory(String key) async => _items[key]?.value;

  @override
  Future<List<RazMemoryItem>> getDurableMemories({String? category}) async {
    if (category == null) return _items.values.toList();
    return _items.values.where((item) => item.category == category).toList();
  }

  @override
  Future<void> clearDurableMemory(String key) async {
    _items.remove(key);
  }
}

final razMemoryStoreProvider = Provider<RazMemoryStore>((ref) {
  return InMemoryRazMemoryStore();
});
