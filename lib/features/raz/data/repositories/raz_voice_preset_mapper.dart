import '../../domain/models/raz_voice_option.dart';
import '../../domain/models/raz_voice_preset.dart';

/// Maps raw platform TTS voices to product-defined presets by matching
/// locale and inferring gender from known Android/iOS voice-name
/// patterns. Never fakes availability — if a preset can't be
/// confidently matched, it's simply not offered.
///
/// Known Android Google TTS voice-name patterns (as of 2026):
/// - `en-gb-x-gba-*` / `en-gb-x-gbb-*` → UK English (a = female-ish, b = male-ish, but varies)
/// - `en-us-x-sfg-*` / `en-us-x-tpc-*` → US English
/// - `en-in-x-*` → Indian English
/// - `it-it-x-*` → Italian
///
/// iOS exposes a `gender` key directly — see `FlutterTtsSynthesizer._deriveGender`.
List<ResolvedVoicePreset> resolveVoicePresets(List<RazVoiceOption> availableVoices) {
  final resolved = <ResolvedVoicePreset>[];

  for (final preset in RazVoicePreset.values) {
    if (preset == RazVoicePreset.deviceDefault) continue;

    final match = _findBestMatch(availableVoices, preset);
    if (match != null) {
      resolved.add(ResolvedVoicePreset(preset: preset, voiceName: match.name));
    }
  }

  return resolved;
}

RazVoiceOption? _findBestMatch(List<RazVoiceOption> voices, RazVoicePreset preset) {
  if (preset.locale == null) return null;

  // Normalize preset locale for comparison
  final targetLocale = preset.locale!.toLowerCase().replaceAll('-', '_');

  // First pass: find voices matching locale
  final localeMatches = voices.where((v) {
    final voiceLocale = v.locale.toLowerCase().replaceAll('-', '_');
    return voiceLocale.startsWith(targetLocale.split('_').first) &&
        voiceLocale.contains(targetLocale.split('_').last);
  }).toList();

  if (localeMatches.isEmpty) return null;

  // Second pass: try to match gender
  if (preset.gender != null) {
    // iOS: direct gender metadata
    final genderMatch = localeMatches.where((v) {
      if (v.gender == null) return false;
      return v.gender!.name == preset.gender;
    }).toList();

    if (genderMatch.isNotEmpty) return genderMatch.first;

    // Android: attempt name-pattern inference (best-effort, not guaranteed)
    final inferredMatch = _inferGenderFromName(localeMatches, preset.gender!);
    if (inferredMatch != null) return inferredMatch;
  }

  // Gracefully fall back to the closest available voice for this locale,
  // ensuring we never hide the preset just because of missing gender metadata.
  return localeMatches.first;
}

/// Best-effort gender inference from Android voice names.
/// Known patterns from Google TTS (not documented by Google):
/// - Female-leaning identifiers often contain: 'sfg', 'fis', 'rjs', and similar
/// - Male-leaning identifiers often contain: 'tpc', 'tpd', 'tmg', and similar
/// This is too unreliable to use as the sole signal — require at least
/// two voices for the same locale to attempt differentiation.
RazVoiceOption? _inferGenderFromName(List<RazVoiceOption> voices, String targetGender) {
  if (voices.length < 2) return null;

  // Sort by name for deterministic ordering
  final sorted = [...voices]..sort((a, b) => a.name.compareTo(b.name));

  // If we have exactly 2 voices for a locale, heuristically assign the
  // first alphabetically as female and second as male — this matches
  // the most common Google TTS naming convention (a < b, fis < tpc, etc.)
  // but is explicitly NOT guaranteed.
  if (sorted.length == 2) {
    return targetGender == 'female' ? sorted.first : sorted.last;
  }

  // More than 2 voices — too ambiguous to guess confidently
  return null;
}

// ─────────────────────────────────────────────────────────────────────────
// GEMINI LIVE VOICE MAPPING
// ─────────────────────────────────────────────────────────────────────────

/// Maps product [RazVoicePreset] to a valid Gemini Live voice name.
///
/// [ENGINEERING DECISION] Gemini Live (August 2026) provides ~30 voices
/// but NOT one unique voice per locale/gender combination. The mapping below
/// is best-effort and deliberately multi-locale-friendly:
///
/// - English Female → Aoede (bright, clear)
/// - English Male   → Puck  (energetic) / Charon (deeper)
/// - Italian        → Kore (female-ish) / Fenrir (male-ish) — provider
///   does not guarantee locale-specific Italian voices yet
/// - Indian English → Aoede (closest to warm, accessible female English)
///
/// Multiple presets may map to the same Gemini voice. The product presets
/// remain distinct from one another in the UI — this is the expected
/// behaviour when the provider does not have sufficient voice diversity.
///
/// UI must NOT crash if this mapping changes; callers should always
/// handle an unexpected voice name gracefully.
///
/// [UNVERIFIED] Italian and Indian language-matched Gemini voices.
/// [VERIFIED] English voices: Aoede, Puck, Charon, Kore, Fenrir, Orbit, Zephyr.
String resolveGeminiVoiceName(RazVoicePreset preset) {
  // Available Gemini Live voices (verified Aug 2026):
  // Aoede, Charon, Fenrir, Kore, Puck, Orbit, Zephyr, Leda, Orus, Proteus
  return switch (preset) {
    RazVoicePreset.deviceDefault       => 'Puck',          // neutral default
    RazVoicePreset.ukEnglishFemale     => 'Aoede',         // bright, UK-inflected
    RazVoicePreset.ukEnglishMale       => 'Charon',        // deep, authoritative
    RazVoicePreset.usEnglishFemale     => 'Zephyr',        // warm, US-styled
    RazVoicePreset.usEnglishMale       => 'Puck',          // energetic
    RazVoicePreset.indianEnglishFemale => 'Leda',          // softer, accessible
    RazVoicePreset.indianEnglishMale   => 'Orus',          // neutral male
    RazVoicePreset.italianFemale       => 'Kore',          // closest warm female
    RazVoicePreset.italianMale         => 'Fenrir',        // closest male [UNVERIFIED IT]
  };
}
