import { defineSecret } from "firebase-functions/params";
import { LlmProvider } from "./llmProvider";
import { GeminiProvider } from "./geminiProvider";
import { SarvamLlmProvider } from "./sarvamLlmProvider";
import { withResilience } from "./resilientProvider";

/**
 * Secret Manager-backed — never a hardcoded string, never committed.
 * Locally resolved from `functions/.secret.local` (gitignored) by the
 * Firebase emulator; in production it must be set once via
 * `firebase functions:secrets:set GEMINI_API_KEY` (requires the project
 * owner's authenticated Firebase CLI).
 */
export const GEMINI_API_KEY = defineSecret("GEMINI_API_KEY");

/**
 * Sarvam LLM is an opt-in provider and is not part of the production RAZ
 * route yet. Keep its credential optional so deploying the Gemini path does
 * not prompt for a secret that is not used. When we enable this provider for
 * a callable, bind `SARVAM_LLM_API_KEY` to that callable and replace this
 * environment lookup with a SecretParam in that deployment change.
 */
function optionalSarvamLlmApiKey(): string | undefined {
  return process.env.SARVAM_LLM_API_KEY || undefined;
}

/**
 * The Model Router — Phase 17 §3. Every provider Vikzar could ever use
 * (Sarvam, Gemini, Claude, OpenAI) satisfies the same {@link LlmProvider} interface.
 */
export type ModelProviderId = "gemini" | "sarvam" | "claude" | "openai" | "local";

export function routeToProvider(preferred: ModelProviderId = "gemini"): LlmProvider {
  switch (preferred) {
    case "sarvam": {
      const key = optionalSarvamLlmApiKey();
      if (!key) throw new Error("SARVAM_LLM_API_KEY is not configured.");
      return withResilience(
        new SarvamLlmProvider(key, process.env.SARVAM_LLM_MODEL || "sarvam-105b-conversations"),
        "sarvam",
      );
    }
    case "gemini":
      return withResilience(new GeminiProvider(GEMINI_API_KEY.value()), "gemini");
    case "claude":
    case "openai":
    case "local":
      throw new Error(
        `No provider registered for "${preferred}" yet.`
      );
  }
}

/**
 * @deprecated Use {@link routeToProvider} — kept as a thin alias so this
 * isn't a breaking rename for any caller still written against the
 * Phase 16 name. New code should call `routeToProvider()` directly.
 */
export function getLlmProvider(): LlmProvider {
  return routeToProvider("gemini");
}
