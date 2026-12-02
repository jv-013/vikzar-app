import { onCall, HttpsError } from "firebase-functions/v2/https";
import { Timestamp } from "firebase-admin/firestore";
import { db } from "../lib/admin";
import { captureReservations } from "../lib/captureReservations";
import { requireIngestionPrincipal, requireOrgInScope, requireTeamInScope } from "../lib/ingestionAuth";
import { parseCompleteSessionPayload } from "../contracts/types";
import { enforceRateLimit } from "../lib/rateLimit";

export const completeSession = onCall(async (request) => {
  const claims = requireIngestionPrincipal(request);
  await enforceRateLimit(request.auth!.uid, "completeSession", { maxCalls: 60, windowSeconds: 60 });
  const payload = parseCompleteSessionPayload(request.data);
  const ref = db().collection("sessions").doc(payload.sessionId);
  await db().runTransaction(async (tx) => {
    const existing = (await tx.get(ref)).data();
    if (!existing) throw new HttpsError("failed-precondition", "Session does not exist.");

    const teamId = existing["teamId"] as string | undefined;
    const measured = existing["captureId"] != null;
    requireTeamInScope(claims, teamId);
    requireOrgInScope(claims, existing["orgId"] as string | undefined);
    if (measured && existing["ingestorUid"] !== request.auth!.uid) {
      throw new HttpsError("permission-denied", "This gateway does not own the capture.");
    }
    if (measured !== ("sampledSeconds" in payload.summaryMetrics)) {
      throw new HttpsError("invalid-argument", "Summary must match the session's capture mode.");
    }

    if (existing["status"] !== "live") {
      if (measured && existing["status"] === payload.status &&
          (existing["endedAt"] as Timestamp | undefined)?.toMillis() === payload.endedAt.getTime()) return;
      throw new HttpsError("failed-precondition", "Session has already ended.");
    }
    if (payload.endedAt.getTime() < (existing["startedAt"] as Timestamp).toMillis()) {
      throw new HttpsError("invalid-argument", "Session end precedes its start.");
    }
    if (measured && teamId != null) {
      const reservations = captureReservations(teamId, existing["playerId"] as string, existing["deviceIds"] as string[]);
      const reservationSnaps = await tx.getAll(...reservations);
      for (const snap of reservationSnaps) {
        if (snap.data()?.["sessionId"] === payload.sessionId) tx.delete(snap.ref);
      }
    }

    tx.update(ref, {
      status: payload.status,
      endedAt: Timestamp.fromDate(payload.endedAt),
      durationSeconds: payload.durationSeconds,
      summaryMetrics: Object.fromEntries(Object.entries(payload.summaryMetrics).filter(([, value]) => value !== undefined)),
      dataCompleteness: payload.dataCompleteness,
      pipelineVersion: payload.pipelineVersion,
      ...(payload.rawDataStoragePath != null ? { rawDataStoragePath: payload.rawDataStoragePath } : {}),
      updatedAt: Timestamp.now(),
    });
  });

  return { sessionId: payload.sessionId, status: payload.status };
});
