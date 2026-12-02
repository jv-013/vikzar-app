import { onCall, HttpsError } from "firebase-functions/v2/https";
import { FieldValue, Timestamp } from "firebase-admin/firestore";
import * as logger from "firebase-functions/logger";
import { db } from "../lib/admin";
import { requireSignedIn } from "../lib/ingestionAuth";
import { enforceRateLimit } from "../lib/rateLimit";
import { parseJoinTeamAsCoachPayload } from "../contracts/types";

/**
 * Coach onboarding's "Join an existing team" mode. A coach must redeem an
 * explicitly minted coach invite; knowing a team ID is never sufficient to
 * self-promote into that team.
 */
export const joinTeamAsCoach = onCall({ enforceAppCheck: true }, async (request) => {
  const uid = requireSignedIn(request);
  const payload = parseJoinTeamAsCoachPayload(request.data);
  await enforceRateLimit(uid, "joinTeamAsCoach", { maxCalls: 5, windowSeconds: 60 });

  const inviteRef = db().collection("teamInvites").doc(payload.inviteCode.trim().toUpperCase());
  const teamId = await db().runTransaction(async (tx) => {
    const inviteSnap = await tx.get(inviteRef);
    const invite = inviteSnap.data();
    if (!inviteSnap.exists || invite?.["active"] !== true || invite?.["role"] !== "coach") {
      throw new HttpsError("not-found", "This coach invite code is invalid or has expired.");
    }
    const teamId = invite["teamId"] as string;
    const teamRef = db().collection("teams").doc(teamId);
    const teamSnap = await tx.get(teamRef);
    if (!teamSnap.exists) throw new HttpsError("not-found", "This team no longer exists.");
    tx.update(teamRef, { coachIds: FieldValue.arrayUnion(uid), updatedAt: Timestamp.now() });
    return teamId;
  });

  logger.info("join_team_as_coach_succeeded", { teamId, uid });
  return { teamId };
});
