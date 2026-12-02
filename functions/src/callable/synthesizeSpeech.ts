import { onCall, HttpsError } from "firebase-functions/v2/https";
import * as logger from "firebase-functions/logger";
import { SARVAM_TTS_API_KEY, synthesizeSarvamSpeech } from "../lib/sarvam/sarvamService";
import { requireSignedIn } from "../lib/ingestionAuth";
import { enforceRateLimit } from "../lib/rateLimit";

const SARVAM_SPEAKERS = new Set(["rohan", "dev", "kabir", "ritu", "kavya", "shubh"]);

/**
 * Callable: synthesizeSpeech
 *
 * Synthesizes high-fidelity voice audio via Sarvam Bulbul:v3 neural TTS API
 * using server-side Secret Manager credentials.
 */
export const synthesizeSpeech = onCall(
  { enforceAppCheck: true, secrets: [SARVAM_TTS_API_KEY] },
  async (request) => {
    const uid = requireSignedIn(request);
    await enforceRateLimit(uid, "synthesizeSpeech", { maxCalls: 30, windowSeconds: 60 });

    const data = request.data as Record<string, unknown>;
    const text = typeof data?.text === "string" ? data.text.trim() : "";
    const speaker = typeof data?.speaker === "string" ? data.speaker.trim() : "rohan";

    if (!text || text.length > 2000 || !SARVAM_SPEAKERS.has(speaker)) {
      throw new HttpsError("invalid-argument", "Use a supported speaker and 1–2000 characters of text.");
    }

    try {
      const audioBase64 = await synthesizeSarvamSpeech(text, speaker);
      logger.info("synthesized_speech_success", { uid, textLength: text.length, speaker });
      return { audioBase64 };
    } catch (err: unknown) {
      logger.error("synthesize_speech_failure", { uid, errorType: err instanceof Error ? err.name : "unknown" });
      throw new HttpsError("unavailable", "Speech synthesis is temporarily unavailable.");
    }
  }
);
