import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';

import '../../domain/models/raz_voice_option.dart';
import '../../domain/repositories/raz_speech_synthesizer.dart';
import '../../domain/utils/raz_text_utils.dart';
import 'audio_player/audio_player.dart';
import 'flutter_tts_synthesizer.dart';

/// The official Sarvam Bulbul TTS synthesizer for RAZ OS.
///
/// Converts arbitrary text (such as Today's Daily Brief, coach notes,
/// tactical updates) into natural high-fidelity Indian-accented speech
/// via Sarvam AI's Bulbul:v3 neural TTS API.
///
/// Falls back seamlessly to [FlutterTtsSynthesizer] if network is unavailable
/// or on unsupported offline platforms.
class SarvamTtsSynthesizer implements RazSpeechSynthesizer {
  SarvamTtsSynthesizer({
    AppAudioPlayer? audioPlayer,
    RazSpeechSynthesizer? fallbackTts,
  }) : _audioPlayer = audioPlayer ?? PlatformAudioPlayer(),
       _fallbackTts = fallbackTts ?? FlutterTtsSynthesizer();

  final AppAudioPlayer _audioPlayer;
  final RazSpeechSynthesizer _fallbackTts;

  String _speaker = 'rohan';
  bool _isSpeaking = false;
  int _generation = 0;

  @override
  bool get isSpeaking => _isSpeaking || _audioPlayer.isPlaying || _fallbackTts.isSpeaking;

  @override
  Future<void> speak(String text) async {
    await stop();
    final cleaned = stripSpeechFormatting(text);
    if (cleaned.isEmpty) return;

    final gen = ++_generation;
    _isSpeaking = true;

    try {
      if (kIsWeb) {
        final functions = FirebaseFunctions.instance;
        final response = await functions.httpsCallable(
          'synthesizeSpeech',
          options: HttpsCallableOptions(timeout: const Duration(seconds: 12)),
        ).call<Map<String, dynamic>>({'text': cleaned, 'speaker': _speaker});
        if (gen != _generation) return;

        final audio = response.data['audioBase64'];
        if (audio is String && audio.isNotEmpty) {
          await _audioPlayer.playBase64Wav(audio);
          return;
        }
      }

      // Fallback to platform TTS if not on web or if remote call failed
      if (gen == _generation) {
        await _fallbackTts.speak(cleaned);
      }
    } catch (e) {
      debugPrint('Error synthesizing speech with Sarvam: $e, falling back to local TTS');
      if (gen == _generation) {
        await _fallbackTts.speak(cleaned);
      }
    } finally {
      if (gen == _generation) {
        _isSpeaking = false;
      }
    }
  }

  @override
  Future<void> speakSentence(String sentence) async {
    await speak(sentence);
  }

  @override
  Future<void> stop() async {
    _generation++;
    _isSpeaking = false;
    await _audioPlayer.stop();
    await _fallbackTts.stop();
  }

  @override
  Future<void> setRate(double rate) => _fallbackTts.setRate(rate);

  @override
  Future<void> setVolume(double volume) => _fallbackTts.setVolume(volume);

  @override
  Future<List<RazVoiceOption>> availableVoices() async {
    if (!kIsWeb) return _fallbackTts.availableVoices();
    return const [
      RazVoiceOption(name: 'Rohan (Sarvam Bulbul)', locale: 'en-IN'),
      RazVoiceOption(name: 'Dev (Sarvam Bulbul)', locale: 'en-IN'),
      RazVoiceOption(name: 'Kabir (Sarvam Bulbul)', locale: 'en-IN'),
      RazVoiceOption(name: 'Ritu (Sarvam Bulbul)', locale: 'en-IN'),
      RazVoiceOption(name: 'Kavya (Sarvam Bulbul)', locale: 'en-IN'),
      RazVoiceOption(name: 'Shubh (Sarvam Bulbul)', locale: 'en-IN'),
    ];
  }

  @override
  Future<void> setVoice(RazVoiceOption voice) async {
    if (!kIsWeb) {
      await _fallbackTts.setVoice(voice);
      return;
    }
    final lower = voice.name.toLowerCase();
    if (lower.contains('dev')) {
      _speaker = 'dev';
    } else if (lower.contains('kabir')) {
      _speaker = 'kabir';
    } else if (lower.contains('ritu')) {
      _speaker = 'ritu';
    } else if (lower.contains('kavya')) {
      _speaker = 'kavya';
    } else if (lower.contains('shubh')) {
      _speaker = 'shubh';
    } else {
      _speaker = 'rohan';
    }
  }
}
