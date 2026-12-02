/**
 * Phase 13 §9 — Firebase App Check enforcement for Cloud Functions.
 *
 * Sensitive player/coach/AI callables are wired with
 * `{ enforceAppCheck: true }`. The laptop ingestion callables deliberately
 * remain claim-authenticated because the gateway is a separately registered
 * non-mobile client and must not be broken by a mobile attestation policy.
 *
 * Correct rollout order for the remaining Firestore/Storage enforcement,
 * once the project owner has done the Console work App Check requires
 * (registering this app with Play Integrity /
 * App Attest / a reCAPTCHA v3 site key — see
 * `lib/services/firebase/app_check_service.dart` on the Flutter side for
 * exactly what's already wired client-side):
 *   1. Ship the client (already sends App Check tokens on callable paths,
 *      per `activateAppCheck()`) to all real users/devices.
 *   2. Confirm token delivery in the Firebase Console's App Check metrics
 *      for each function — real traffic should show as "verified", not
 *      "unmetered"/failing.
 *   3. Only then, enable Firestore/Storage App Check enforcement in the
 *      Firebase Console and redeploy any additional callable paths.
 *
 * `startSession`/`ingestLiveTick`/`completeSession`/`submitAlert`/
 * `submitReport` are called by the laptop ingestion pipeline specifically
 * — that pipeline would need its own App Check registration (Firebase
 * App Check supports non-Firebase/service clients via a custom token
 * exchange) before enforcement is turned on for those five, or every
 * laptop deployment breaks simultaneously.
 */
// Code enforcement is live; Console registration for every shipped client
// (especially Web reCAPTCHA) remains an operator-owned release step.
export const APP_CHECK_CALLABLE_ENFORCEMENT_ENABLED = true;
