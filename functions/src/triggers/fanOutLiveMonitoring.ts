import { onDocumentWritten } from "firebase-functions/v2/firestore";
import { Timestamp } from "firebase-admin/firestore";
import { db } from "../lib/admin";

export const fanOutLiveMonitoring = onDocumentWritten(
  "sessions/{sessionId}/live/current",
  async (event) => {
    const tick = event.data?.after.data();
    const teamId = tick?.["teamId"] as string | undefined;
    if (!tick || teamId == null) return;

    const sessionId = event.params.sessionId;
    const playerId = tick["playerId"] as string;
    const sequence = tick["sequenceNumber"] as number;
    const metrics = tick["metrics"] as Record<string, unknown>;
    const sessionRef = db().collection("sessions").doc(sessionId);
    const liveRef = db().collection("teams").doc(teamId).collection("liveMonitoring").doc(playerId);
    const userRef = db().collection("users").doc(playerId);

    await db().runTransaction(async (tx) => {
      const [sessionSnap, liveSnap, userSnap] = await tx.getAll(sessionRef, liveRef, userRef);
      const session = sessionSnap.data();
      if (session?.["status"] !== "live" || session["teamId"] !== teamId || session["playerId"] !== playerId) return;

      const current = liveSnap.data();
      const startedAt = session["startedAt"] as Timestamp;
      if (current?.["sessionId"] === sessionId) {
        if ((current["sequenceNumber"] ?? -1) >= sequence) return;
      } else if (current && ((current["sessionStartedAt"] as Timestamp | undefined)?.toMillis() ?? 0) >= startedAt.toMillis()) {
        return;
      }

      tx.set(liveRef, {
        playerId,
        sessionId,
        sessionStartedAt: startedAt,
        sequenceNumber: sequence,
        displayName: userSnap.data()?.["displayName"] ?? "",
        connectionStatus: tick["connectionStatus"],
        lastTickAt: tick["tickTimestamp"],
        ...("peakAccelerationG" in metrics
          ? { captureId: session["captureId"], peakAccelerationG: metrics["peakAccelerationG"] }
          : {
              currentRiskScore: metrics["riskScore"],
              currentRiskLevel: metrics["riskLevel"],
              currentLoad: metrics["currentLoad"],
              cumulativeImpacts: metrics["cumulativeImpacts"],
            }),
        ...(tick["deviceBattery"] != null ? { deviceBattery: tick["deviceBattery"] } : {}),
        updatedAt: Timestamp.now(),
      });
    });
  }
);
