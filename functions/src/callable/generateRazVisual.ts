import { onCall, HttpsError } from "firebase-functions/v2/https";
import * as logger from "firebase-functions/logger";
import { GEMINI_API_KEY, routeToProvider } from "../lib/ai/aiService";
import { requireSignedIn } from "../lib/ingestionAuth";
import { enforceRateLimit } from "../lib/rateLimit";
import { buildPlayerContext } from "../lib/intelligence/razContext";

/**
 * Callable: generateRazVisual
 *
 * Stacks Gemini Multimodal / AI Intelligence with RAZ to generate dynamic,
 * high-fidelity visual tactical cards, workout progressions, and drill diagrams.
 * Synchronized with the player's persistent Firestore memory store.
 */
export const generateRazVisual = onCall({ enforceAppCheck: true, secrets: [GEMINI_API_KEY] }, async (request) => {
  const uid = requireSignedIn(request);
  await enforceRateLimit(uid, "generateRazVisual", { maxCalls: 20, windowSeconds: 60 });

  const data = request.data as Record<string, unknown>;
  const topic = typeof data?.topic === "string" ? data.topic.trim() : "";
  if (!topic) {
    throw new HttpsError("invalid-argument", 'The "topic" field is required.');
  }

  const playerContext = await buildPlayerContext(uid).catch(() => null);
  const memorySnippet = playerContext?.memories?.length
    ? `Player Profile Context: Position: ${playerContext.position || "Player"}, Status: ${playerContext.trainingStatus || "Active"}. Known Athlete Facts & History: ${playerContext.memories.map((m) => m.fact).join("; ")}.`
    : "";

  const prompt = [
    `You are RAZ, Vikzar's AI Football Operating System.`,
    memorySnippet,
    `A user requested a visual artifact for tactical drill or training insight: "${topic}".`,
    `Generate a single valid JSON object representing the visual artifact tailored to this athlete.`,
    `Choose the most relevant format from:`,
    `1. Dashboard: {"type": "dashboard", "title": string, "subtitle": string, "metrics": [{"label": string, "value": string, "unit": string, "statusColor": "green"|"amber"|"red"}]}`,
    `2. Comparison: {"type": "comparison", "title": string, "periodA": string, "periodB": string, "items": [{"metric": string, "valueA": string, "valueB": string, "changePercentage": number}]}`,
    `3. Flowchart: {"type": "flowchart", "title": string, "steps": string[]}`,
    `4. Summary: {"type": "summary", "title": string, "bulletPoints": string[], "highlight": string}`,
    `Output raw JSON only. Do not wrap in markdown or backticks.`,
  ].filter(Boolean).join("\n");

  try {
    const raw = await routeToProvider("gemini").generateText([
      { role: "user", content: prompt },
    ]);

    let clean = raw.trim();
    if (clean.startsWith("```")) {
      clean = clean.replace(/^```json?\s*/i, "").replace(/\s*```$/, "");
    }

    if (clean.length > 12_000) {
      throw new Error("Visual artifact exceeded the response size limit.");
    }
    const artifact = JSON.parse(clean) as Record<string, unknown>;
    const validTypes = new Set(["dashboard", "comparison", "flowchart", "summary"]);
    if (
      artifact == null ||
      typeof artifact !== "object" ||
      !validTypes.has(artifact.type as string) ||
      typeof artifact.title !== "string" ||
      artifact.title.length > 200
    ) {
      throw new Error("Gemini returned an invalid visual artifact.");
    }
    logger.info("Successfully generated RAZ visual artifact", { uid, topic, type: artifact.type });
    return { artifact };
  } catch (err: unknown) {
    logger.error("Failed to generate visual artifact with Gemini", { uid, err });
    const msg = err instanceof Error ? err.message : "Visual generation failed";
    throw new HttpsError("internal", msg);
  }
});
