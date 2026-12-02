import { onCall, HttpsError } from "firebase-functions/v2/https";
import { Timestamp } from "firebase-admin/firestore";
import { db } from "../lib/admin";
import { requireIngestionPrincipal, requireOrgInScope, requireTeamInScope } from "../lib/ingestionAuth";
import { captureReservations } from "../lib/captureReservations";
import { enforceRateLimit } from "../lib/rateLimit";
import { parseStartSessionPayload } from "../contracts/types";

export const startSession = onCall(async (request) => {
  const claims = requireIngestionPrincipal(request);
  await enforceRateLimit(request.auth!.uid, "startSession", { maxCalls: 60, windowSeconds: 60 });
  const payload = parseStartSessionPayload(request.data);
  const uid = request.auth!.uid;
  const { sessionId, playerId, teamId, deviceIds, captureId } = payload;
  requireTeamInScope(claims, teamId);
  requireOrgInScope(claims, payload.orgId);
  if (captureId != null && teamId == null) {
    throw new HttpsError("invalid-argument", "A measured capture must belong to a team.");
  }

  const ref = db().collection("sessions").doc(sessionId);
  const now = Timestamp.now();
  const startedAt = Timestamp.fromDate(payload.startedAt);

  await db().runTransaction(async (tx) => {
    const existing = (await tx.get(ref)).data();
    if (existing) {
      if (
        captureId != null && existing["captureId"] === captureId &&
        existing["ingestorUid"] === uid && existing["playerId"] === playerId &&
        existing["teamId"] === teamId && existing["status"] === "live" &&
        existing["type"] === payload.type &&
        JSON.stringify(existing["deviceIds"]) === JSON.stringify(deviceIds)
      ) return;
      throw new HttpsError("already-exists", "A session with this ID already exists.");
    }

    let playerDisplayName: string | undefined;
    if (captureId != null && teamId != null) {
      const team = db().collection("teams").doc(teamId);
      const reservations = captureReservations(teamId, playerId, deviceIds);
      const [teamSnap, memberSnap, ...reservationSnaps] = await tx.getAll(
        team, team.collection("members").doc(playerId), ...reservations
      );
      const member = memberSnap.data();
      if (!teamSnap.exists || member?.["role"] !== "player" || member["status"] !== "active") {
        throw new HttpsError("failed-precondition", "The player must be on the active team roster.");
      }
      if (reservationSnaps.some((snap) => snap.exists)) {
        throw new HttpsError("failed-precondition", "The player or one of the wearables is already recording.");
      }
      if (typeof member["displayName"] === "string" && member["displayName"].trim()) {
        playerDisplayName = member["displayName"];
      }
      for (const reservation of reservations) tx.create(reservation, { sessionId });
    }

    tx.create(ref, {
      sessionId,
      playerId,
      ...(playerDisplayName == null ? {} : { playerDisplayName }),
      ...(teamId != null ? { teamId } : {}),
      ...(payload.orgId != null ? { orgId: payload.orgId } : {}),
      ...(captureId != null ? { captureId, ingestorUid: uid } : {}),
      type: payload.type,
      deviceIds,
      status: "live",
      startedAt,
      generatedBy: "laptop_ingestion_pipeline",
      createdAt: now,
      updatedAt: now,
    });
  });
  return { sessionId, playerId };
});
