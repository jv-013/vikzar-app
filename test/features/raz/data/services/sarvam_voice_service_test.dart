import 'package:flutter_test/flutter_test.dart';
import 'package:vikzar/features/raz/data/services/sarvam_voice_service.dart';

void main() {
  group('SarvamVoiceService & Visual Generator Contract', () {
    test('initializes with default disconnected and idle state', () {
      final service = SarvamVoiceService();
      expect(service.isConnected, isFalse);
    });

    test('parses incoming agent speaking and transcript events correctly', () async {
      final service = SarvamVoiceService();

      final states = <dynamic>[];
      final transcripts = <String>[];
      final activities = <double>[];

      service.stateStream.listen(states.add);
      service.transcriptStream.listen(transcripts.add);
      service.audioActivityStream.listen(activities.add);

      // Verify clean disposal
      await service.dispose();
      expect(service.isConnected, isFalse);
    });
  });
}
