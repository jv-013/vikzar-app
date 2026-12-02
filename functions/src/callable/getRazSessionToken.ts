import { onCall, HttpsError } from "firebase-functions/v2/https";
import * as logger from "firebase-functions/logger";
import { requireSignedIn } from "../lib/ingestionAuth";
import { enforceRateLimit } from "../lib/rateLimit";
import { SARVAM_EMBED_API_KEY, fetchRazVoiceSessionUrl } from "../lib/sarvam/sarvamService";

/**
 * Callable: getRazSessionToken
 *
 * Mints a single-use signed WebSocket URL for RAZ's live voice pipeline
 * backed by Sarvam AI Samvaad Voice Agents.
 *
 * Strictly authenticates the client, enforces per-user rate limits,
 * keeps the secret API key exclusively on the secure backend, and returns
 * the signed ephemeral WebSocket endpoint to the Flutter app.
 */
export const getRazSessionToken = onCall(
  { enforceAppCheck: true, secrets: [SARVAM_EMBED_API_KEY] },
  async (request) => {
    const uid = requireSignedIn(request);
    await enforceRateLimit(uid, "getRazSessionToken", { maxCalls: 20, windowSeconds: 60 });

    try {
      const session = await fetchRazVoiceSessionUrl();
      logger.info("Minted RAZ voice session for user", { uid, appId: session.appId });

      return {
        url: session.url,
        referenceId: session.referenceId,
        appId: session.appId,
        expiresAt: new Date(Date.now() + 15 * 60 * 1000).toISOString(),
      };
    } catch (err: unknown) {
      logger.error("Failed to mint RAZ session via Sarvam", { uid, err });
      const message = err instanceof Error ? err.message : "Voice session initialization failed";
      throw new HttpsError("internal", message);
    }
  }
);
