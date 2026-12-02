import { defineBoolean, defineSecret } from "firebase-functions/params";
import * as logger from "firebase-functions/logger";

export const SUPERMEMORY_API_KEY = defineSecret("SUPERMEMORY_API_KEY");

export const RAZ_SUPERMEMORY_ENABLED = defineBoolean("RAZ_SUPERMEMORY_ENABLED", { default: false });

// Supermemory's current multi-tenant API uses containerTag for isolation.
// Keep the app-level name `namespace` so callers remain provider-agnostic.
const SUPERMEMORY_BASE_URL = "https://api.supermemory.ai";

export interface SupermemorySearchResult {
  id?: string;
  content: string;
  score?: number;
  metadata?: Record<string, unknown>;
}

/**
 * Searches episodic memories in Supermemory for a specific namespace.
 * Namespace pattern:
 * - `athlete_${uid}` for player-specific medical, rehab, and performance context.
 * - `team_${teamId}` for squad observations, tactical learnings, and match reviews.
 */
export async function searchMemories(params: {
  namespace: string;
  query: string;
  limit?: number;
}): Promise<string[]> {
  if (!RAZ_SUPERMEMORY_ENABLED.value()) return [];
  const apiKey = SUPERMEMORY_API_KEY.value();
  if (!apiKey) {
    logger.warn("SUPERMEMORY_API_KEY is not configured. Skipping Supermemory search.");
    return [];
  }

  try {
    const url = `${SUPERMEMORY_BASE_URL}/v4/search`;
    const response = await fetch(url, {
      method: "POST",
      headers: {
        "Authorization": `Bearer ${apiKey}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        q: params.query,
        containerTag: params.namespace,
        searchMode: "memories",
        limit: params.limit ?? 5,
      }),
    });

    if (!response.ok) {
      logger.warn("supermemory_search_rejected", { status: response.status });
      return [];
    }

    const data = (await response.json()) as {
      results?: Array<{ content?: string; memory?: string; chunk?: { content?: string } }>;
    };
    const results = data.results ?? [];
    return results
      .map((r) => r.memory || r.content || r.chunk?.content || "")
      .filter((text): text is string => typeof text === "string" && text.trim().length > 0)
      .slice(0, params.limit ?? 5);
  } catch (error) {
    logger.error("Failed to query Supermemory:", error);
    return [];
  }
}

/**
 * Ingests a new episodic memory document into Supermemory.
 * Used for post-session digests, coach observations, rehab updates, and player feedback.
 */
export async function addMemoryDocument(params: {
  namespace: string;
  content: string;
}): Promise<boolean> {
  if (!RAZ_SUPERMEMORY_ENABLED.value()) return false;
  const apiKey = SUPERMEMORY_API_KEY.value();
  if (!apiKey) {
    logger.warn("SUPERMEMORY_API_KEY is not configured. Skipping Supermemory ingest.");
    return false;
  }

  try {
    const url = `${SUPERMEMORY_BASE_URL}/v3/documents`;
    const response = await fetch(url, {
      method: "POST",
      headers: {
        "Authorization": `Bearer ${apiKey}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        content: params.content,
        containerTag: params.namespace,
      }),
    });

    if (!response.ok) {
      logger.warn("supermemory_ingest_rejected", { status: response.status });
      return false;
    }

    logger.info(`Successfully ingested episodic memory into namespace: ${params.namespace}`);
    return true;
  } catch (error) {
    logger.error("Failed to ingest document into Supermemory:", error);
    return false;
  }
}
