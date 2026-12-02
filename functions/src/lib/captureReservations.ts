import { db } from "./admin";

export function captureReservations(teamId: string, playerId: string, deviceIds: string[]) {
  return [
    db().collection("teams").doc(teamId).collection("_activeCaptures").doc(playerId),
    ...deviceIds.map((deviceId) => db().collection("_captureDevices").doc(deviceId)),
  ];
}
