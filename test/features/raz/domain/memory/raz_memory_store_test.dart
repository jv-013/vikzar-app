import 'package:flutter_test/flutter_test.dart';
import 'package:vikzar/features/raz/domain/memory/raz_memory_store.dart';

void main() {
  group('RazMemoryStore', () {
    late RazMemoryStore store;

    setUp(() {
      store = InMemoryRazMemoryStore();
    });

    test('saves and retrieves durable memory items', () async {
      await store.saveDurableMemory(
        'dominant_foot_note',
        'Working on weak foot crossing accuracy',
        category: 'training',
      );

      final value = await store.getDurableMemory('dominant_foot_note');
      expect(value, equals('Working on weak foot crossing accuracy'));
    });

    test('filters durable memories by category', () async {
      await store.saveDurableMemory('pref_voice', 'uk_female', category: 'settings');
      await store.saveDurableMemory('warmup_note', '15m dynamic stretch', category: 'training');

      final trainingMemories = await store.getDurableMemories(category: 'training');
      expect(trainingMemories.length, equals(1));
      expect(trainingMemories.first.key, equals('warmup_note'));

      final allMemories = await store.getDurableMemories();
      expect(allMemories.length, equals(2));
    });

    test('clears durable memory item correctly', () async {
      await store.saveDurableMemory('temp_key', 'temp_value');
      await store.clearDurableMemory('temp_key');

      final val = await store.getDurableMemory('temp_key');
      expect(val, isNull);
    });
  });
}
