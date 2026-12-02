import { randomUUID } from "node:crypto";
import { HttpsError } from "firebase-functions/v2/https";
import { db } from "../../src/lib/admin";
import { joinTeamWithInvite } from "../../src/callable/joinTeamWithInvite";
import { startSession } from "../../src/callable/startSession";
import { ingestLiveTick } from "../../src/callable/ingestLiveTick";
import { completeSession } from "../../src/callable/completeSession";
import { fanOutLiveMonitoring } from "../../src/triggers/fanOutLiveMonitoring";
import { onSessionCompleted } from "../../src/triggers/onSessionCompleted";

const describeEmulator = process.env.FIRESTORE_EMULATOR_HOST ? describe : describe.skip;
const runCallable = (callable: { run: (request: any) => Promise<any> }, request: any) => callable.run(request);

describeEmulator("squad capture with Firestore", () => {
  jest.setTimeout(60_000);

  it("onboards five players and isolates live ticks, replays, and terminal capture state", async () => {
    const suffix = randomUUID().slice(0, 8);
    const teamId = `team_${suffix}`;
    const outsider = `outside_${suffix}`;
    const invite = `DEMO-${suffix.toUpperCase()}`;
    const gateway = `gateway_${suffix}`;
    const claims = { uid: gateway, ingestor: true, orgId: "pilot", teamIds: [teamId] };
    const auth = { uid: gateway, token: claims } as any;
    const players = Array.from({ length: 5 }, (_, index) => ({
      uid: `player_${suffix}_${index}`,
      sessionId: randomUUID(),
      peak: index + 2.25,
      deviceId: `VKZ-POD-L-${suffix}${index}`,
    }));
    const firestore = db();
    const teamRef = firestore.collection("teams").doc(teamId);
    const projection = teamRef.collection("liveMonitoring");
    await Promise.all([
      teamRef.set({ name: "Pilot", coachIds: [`coach_${suffix}`] }),
      firestore.collection("teamInvites").doc(invite).set({ active: true, teamId }),
      ...players.map(({ uid }) => firestore.collection("users").doc(uid).set({
        displayName: uid, workspaces: { player: {} },
      })),
    ]);
    await Promise.all(players.map(({ uid }) => runCallable(joinTeamWithInvite, {
      auth: { uid, token: { uid } } as typeof auth, data: { inviteCode: invite },
    })));
    expect((await teamRef.collection("members").get()).size).toBe(5);

    const startedAt = new Date(Date.now() - 3000).toISOString();
    const startPayload = (player: typeof players[number]) => ({
      teamId, captureId: `capture_${suffix}`, playerId: player.uid, sessionId: player.sessionId,
      deviceIds: [player.deviceId], type: "training", startedAt,
    });
    await Promise.all(players.map((player) => runCallable(startSession, { auth, data: startPayload(player) })));
    await expect(runCallable(startSession, { auth, data: startPayload(players[0]!) })).resolves.toBeDefined();
    await expect(runCallable(startSession, {
      auth, data: { ...startPayload(players[0]!), playerId: outsider, sessionId: randomUUID() },
    })).rejects.toMatchObject({ code: "failed-precondition" });
    await expect(runCallable(startSession, {
      auth, data: { ...startPayload(players[1]!), sessionId: randomUUID(), deviceIds: [players[0]!.deviceId] },
    })).rejects.toMatchObject({ code: "failed-precondition" });
    const tick = (player: typeof players[number], sequenceNumber: number, peak: number) => ({
      teamId, playerId: player.uid, sessionId: player.sessionId,
      sequenceNumber, tickTimestamp: new Date().toISOString(),
      connectionStatus: "connected", metrics: { peakAccelerationG: peak },
    });
    await expect(runCallable(ingestLiveTick, {
      auth, data: { ...tick(players[0]!, 0, 10), playerId: players[1]!.uid },
    })).rejects.toBeInstanceOf(HttpsError);
    await expect(runCallable(ingestLiveTick, {
      auth: { uid: outsider, token: claims } as typeof auth,
      data: tick(players[0]!, 0, 10),
    })).rejects.toMatchObject({ code: "permission-denied" });

    const source = (sessionId: string) => firestore.collection("sessions").doc(sessionId).collection("live").doc("current");
    const emit = (sessionId: string, after: Awaited<ReturnType<ReturnType<typeof source>["get"]>>) =>
      fanOutLiveMonitoring.run({
        params: { sessionId }, data: { after },
      } as Parameters<typeof fanOutLiveMonitoring.run>[0]);
    await Promise.all(players.map(async (player) => {
      await runCallable(ingestLiveTick, { auth, data: tick(player, 1, 0.75) });
      const older = await source(player.sessionId).get();
      await runCallable(ingestLiveTick, { auth, data: tick(player, 2, player.peak) });
      await emit(player.sessionId, await source(player.sessionId).get());
      await emit(player.sessionId, older);
    }));
    const rows = await projection.get();
    expect(rows.docs.map((row) => [row.id, row.get("peakAccelerationG")])).toEqual(
      players.map((player) => [player.uid, player.peak])
    );
    for (const row of rows.docs) {
      expect(row.get("sequenceNumber")).toBe(2);
      expect(row.get("currentRiskScore")).toBeUndefined();
    }

    const player = players[0]!;
    const sessionRef = firestore.collection("sessions").doc(player.sessionId);
    const before = await sessionRef.get();
    const endPayload = {
      sessionId: player.sessionId, endedAt: new Date().toISOString(), durationSeconds: 3,
      summaryMetrics: { peakAccelerationG: player.peak, sampledSeconds: 2 },
      status: "completed_with_gaps", dataCompleteness: 2 / 3, pipelineVersion: "pod-measurements-v1",
    };
    await runCallable(completeSession, { auth, data: endPayload });
    await runCallable(completeSession, { auth, data: endPayload });
    await onSessionCompleted.run({
      id: randomUUID(), params: { sessionId: player.sessionId },
      data: { before, after: await sessionRef.get() },
    } as Parameters<typeof onSessionCompleted.run>[0]);
    await emit(player.sessionId, await source(player.sessionId).get());
    expect((await projection.get()).size).toBe(4);
    expect((await projection.doc(player.uid).get()).exists).toBe(false);
    expect((await sessionRef.get()).get("summaryMetrics.sampledSeconds")).toBe(2);
    await expect(runCallable(startSession, {
      auth, data: { ...startPayload(player), captureId: randomUUID(), sessionId: randomUUID() },
    })).resolves.toBeDefined();
  });
});
