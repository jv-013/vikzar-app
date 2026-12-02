import { HttpsError, onCall } from "firebase-functions/v2/https";
import { db } from "../lib/admin";
import { requireCoachOfTeam } from "../lib/coachAuth";
import { requireSignedIn } from "../lib/ingestionAuth";
import { RAZ_SUPERMEMORY_ENABLED, SUPERMEMORY_API_KEY, addMemoryDocument } from "../lib/memory/supermemoryService";
import { enforceRateLimit } from "../lib/rateLimit";
import { optionalBoundedString, optionalEnum, requireBoundedString, requireExactShape } from "../lib/validation";

const CATEGORIES = ["coach_observation", "post_session_digest", "rehab_note", "player_feedback"] as const;

export const recordEpisodicMemory = onCall({ enforceAppCheck: true, secrets: [SUPERMEMORY_API_KEY] }, async (request) => {
  const uid = requireSignedIn(request);
  await enforceRateLimit(uid, "recordEpisodicMemory", { maxCalls: 20, windowSeconds: 60 });

  const data: unknown = request.data;
  requireExactShape(data, ["teamId", "playerId", "content", "category"]);
  const teamId = optionalBoundedString(data, "teamId", 128);
  const playerId = optionalBoundedString(data, "playerId", 128);
  if ([teamId, playerId].some((id) => id != null && !/^[A-Za-z0-9_-]+$/.test(id))) {
    throw new HttpsError("invalid-argument", "Invalid team or player identifier.");
  }
  const content = requireBoundedString(data, "content", 2000).trim();
  if (!content) throw new HttpsError("invalid-argument", "Content is required.");
  const category = optionalEnum(data, "category", CATEGORIES) ?? (teamId ? "coach_observation" : "player_feedback");

  let namespace = `athlete_${uid}`;
  if (teamId != null) {
    await requireCoachOfTeam(request, teamId);
    if (playerId != null) {
      const member = await db().collection("teams").doc(teamId).collection("members").doc(playerId).get();
      if (member.data()?.["role"] !== "player" || member.data()?.["status"] !== "active") {
        throw new HttpsError("permission-denied", "Player is not on the active team roster.");
      }
    }
    namespace = playerId == null ? `team_${teamId}` : `athlete_${playerId}`;
  } else if (playerId != null && playerId !== uid) {
    throw new HttpsError("permission-denied", "Team scope is required to write another player's memory.");
  }
  if (!RAZ_SUPERMEMORY_ENABLED.value()) {
    throw new HttpsError("failed-precondition", "External memory is disabled.");
  }

  const success = await addMemoryDocument({ namespace, content: `[${category}] ${content}` });
  if (!success) throw new HttpsError("unavailable", "Memory could not be saved.");
  return { success: true };
});
