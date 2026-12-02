import { onCall } from "firebase-functions/v2/https";
import { Timestamp } from "firebase-admin/firestore";
import * as logger from "firebase-functions/logger";
import { db } from "../lib/admin";
import { requireCoachOfTeam } from "../lib/coachAuth";
import { generateInviteCode } from "../lib/inviteCode";
import { enforceRateLimit } from "../lib/rateLimit";
import { parseCreateTeamInvitePayload } from "../contracts/types";

/**
 * Coach team invites. Returns the team's current active invite code for the
 * requested role, generating one if none exists
 * (covers teams created before this function existed). `regenerate:
 * true` deactivates the previous code and issues a fresh one — the old
 * code stops working immediately, matching "Manage Team"'s expectation
 * that a coach can revoke a code that's leaked or been shared too
 * widely.
 */
export const createTeamInvite = onCall({ enforceAppCheck: true }, async (request) => {
  const payload = parseCreateTeamInvitePayload(request.data);
  const coachUid = await requireCoachOfTeam(request, payload.teamId);
  await enforceRateLimit(coachUid, "createTeamInvite", { maxCalls: 5, windowSeconds: 60 });

  const invitesRef = db().collection("teamInvites");
  const now = Timestamp.now();
  const role = payload.role ?? "player";

  if (!payload.regenerate) {
    const existing = await invitesRef
      .where("teamId", "==", payload.teamId)
      .where("active", "==", true)
      .where("role", "==", role)
      .limit(1)
      .get();
    if (!existing.empty) {
      logger.info("create_team_invite_reused_existing", { teamId: payload.teamId });
      return { inviteCode: existing.docs[0]!.id };
    }
  }

  const code = generateInviteCode();
  await db().runTransaction(async (tx) => {
    if (payload.regenerate) {
      const previous = await tx.get(
        invitesRef
          .where("teamId", "==", payload.teamId)
          .where("active", "==", true)
          .where("role", "==", role)
      );
      for (const doc of previous.docs) {
        tx.update(doc.ref, { active: false, deactivatedAt: now });
      }
    }
    tx.set(invitesRef.doc(code), {
      code,
      teamId: payload.teamId,
      role,
      active: true,
      createdBy: coachUid,
      createdAt: now,
    });
  });

  logger.info("create_team_invite_succeeded", { teamId: payload.teamId, role, regenerate: payload.regenerate ?? false });
  return { inviteCode: code };
});
