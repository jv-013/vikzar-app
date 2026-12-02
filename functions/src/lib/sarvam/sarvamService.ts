import { defineSecret } from "firebase-functions/params";

/**
 * Sarvam AI Samvaad Voice Agent credentials & runtime configuration.
 * Backed by Secret Manager — never hardcoded, never committed.
 */
export const SARVAM_EMBED_API_KEY = defineSecret("SARVAM_EMBED_API_KEY");

export const SARVAM_ORG_ID = "01a07676-25d4-7a64-830f-1c532ab3ec91";
export const SARVAM_WORKSPACE_ID = "01a07676-25dd-79aa-8d01-4fe6d11e4951";
export const SARVAM_APP_ID = "Raz-by-Vikz-bf083e6e-8b90";
export const SARVAM_BASE_URL = "https://apps.sarvam.ai/api";

export interface SarvamSessionResult {
  url: string;
  referenceId?: string;
  appId: string;
}

/**
 * Fetches a signed single-use WebSocket URL for a real-time conversational
 * voice session with RAZ powered by the Sarvam Voice Agents pipeline.
 */
export async function fetchRazVoiceSessionUrl(apiKeyOverride?: string): Promise<SarvamSessionResult> {
  const apiKey = apiKeyOverride || SARVAM_EMBED_API_KEY.value();
  if (!apiKey) {
    throw new Error("SARVAM_EMBED_API_KEY is not configured or empty.");
  }

  const endpoint = `${SARVAM_BASE_URL}/app-runtime/orgs/${SARVAM_ORG_ID}/workspaces/${SARVAM_WORKSPACE_ID}/apps/${SARVAM_APP_ID}/url?interaction_type=call`;

  const res = await fetch(endpoint, {
    method: "GET",
    headers: {
      "X-API-Key": apiKey,
      "Content-Type": "application/json",
    },
  });

  if (!res.ok) {
    const errorText = await res.text().catch(() => "");
    throw new Error(`Sarvam app-runtime returned HTTP ${res.status}: ${errorText}`);
  }

  const data = (await res.json()) as { url?: string; reference_id?: string; referenceId?: string };
  if (!data?.url) {
    throw new Error("Sarvam app-runtime response did not contain a signed WebSocket URL.");
  }

  return {
    url: data.url,
    referenceId: data.reference_id || data.referenceId,
    appId: SARVAM_APP_ID,
  };
}

export const SARVAM_TTS_API_KEY = defineSecret("SARVAM_TTS_API_KEY");

/**
 * Synthesizes high-fidelity speech for arbitrary text (Daily Brief, summaries)
 * using Sarvam AI Bulbul:v3 neural TTS API.
 */
export async function synthesizeSarvamSpeech(
  text: string,
  speaker = "rohan",
  apiKeyOverride?: string
): Promise<string> {
  const apiKey = apiKeyOverride || SARVAM_TTS_API_KEY.value();
  if (!apiKey) {
    throw new Error("SARVAM_TTS_API_KEY is not configured or empty.");
  }

  const endpoint = "https://api.sarvam.ai/text-to-speech";
  const res = await fetch(endpoint, {
    method: "POST",
    headers: {
      "api-subscription-key": apiKey,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      inputs: [text],
      target_language_code: "en-IN",
      speaker,
      model: "bulbul:v3",
    }),
  });

  if (!res.ok) {
    const errorText = await res.text().catch(() => "");
    throw new Error(`Sarvam Bulbul TTS returned HTTP ${res.status}: ${errorText}`);
  }

  const data = (await res.json()) as { audios?: string[] };
  if (!data?.audios || data.audios.length === 0) {
    throw new Error("Sarvam Bulbul TTS returned empty audio list.");
  }

  return data.audios[0];
}
