import { onDocumentWritten } from "firebase-functions/v2/firestore";
import { Timestamp } from "firebase-admin/firestore";
import * as logger from "firebase-functions/logger";
import { db } from "../lib/admin";

/**
 * Publishes only the roster-safe subset of a player profile onto the team's
 * member document. Coaches never need to read `users/{uid}` (which contains
 * private account data such as email), and Firestore documents cannot expose
 * only selected fields. The member projection is therefore the privacy
 * boundary for coach-facing roster/detail screens.
 */
export const onUserProfileWritten = onDocumentWritten("users/{uid}", async (event) => {
  const before = event.data?.before.data();
  const after = event.data?.after.data();
  const beforeTeamId = before?.["workspaces"]?.["player"]?.["teamId"] as string | undefined;
  const afterTeamId = after?.["workspaces"]?.["player"]?.["teamId"] as string | undefined;
  const teamIds = new Set([beforeTeamId, afterTeamId].filter((id): id is string => typeof id === "string"));
  if (teamIds.size === 0 || !after) return;

  const playerProfile = (after["playerProfile"] ?? {}) as Record<string, unknown>;
  const projection = {
    uid: event.params.uid,
    displayName: typeof after["displayName"] === "string" ? after["displayName"] : "",
    ...(typeof after["avatarUrl"] === "string" ? { avatarUrl: after["avatarUrl"] } : {}),
    ...(typeof playerProfile["position"] === "string" ? { position: playerProfile["position"] } : {}),
    ...(typeof playerProfile["trainingStatus"] === "string"
      ? { trainingStatus: playerProfile["trainingStatus"] }
      : {}),
    ...(Array.isArray(playerProfile["injuryTypes"])
      ? { injuryTypes: playerProfile["injuryTypes"].filter((value): value is string => typeof value === "string").slice(0, 10) }
      : {}),
    ...(typeof playerProfile["recoveryTimeframe"] === "string"
      ? { recoveryTimeframe: playerProfile["recoveryTimeframe"] }
      : {}),
    updatedAt: Timestamp.now(),
  };

  await Promise.all(
    Array.from(teamIds).map(async (teamId) => {
      const memberRef = db().collection("teams").doc(teamId).collection("members").doc(event.params.uid);
      const memberSnap = await memberRef.get();
      if (memberSnap.exists) await memberRef.set(projection, { merge: true });
    })
  );
  logger.info("player_roster_projection_updated", { uid: event.params.uid, teamCount: teamIds.size });
});
