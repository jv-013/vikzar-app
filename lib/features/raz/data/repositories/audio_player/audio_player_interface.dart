abstract interface class AppAudioPlayer {
  bool get isPlaying;
  Future<void> playBase64Wav(String base64Wav);
  Future<void> stop();
}
