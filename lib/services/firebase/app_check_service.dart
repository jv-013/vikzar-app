import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';

/// Phase 13 §9 — activates Firebase App Check so Firebase resources can
/// eventually be restricted to genuine Vikzar clients only.
///
/// **What this does today:** attaches the App Check SDK to every
/// platform with the correct provider for its build mode — debug builds
/// use the debug provider (per-install token, registered manually in the
/// Firebase Console), release builds use the platform's real attestation
/// (Play Integrity on Android, App Attest on iOS/macOS). Web only
/// activates if a reCAPTCHA Enterprise site key is supplied via
/// `--dart-define=RECAPTCHA_V3_SITE_KEY=...` — there is no key
/// committed to this repo, so Web App Check is inert (silently skipped,
/// logged once) until the project owner creates a reCAPTCHA Enterprise key in
/// the Google Cloud Console and supplies it at build time.
///
/// User-facing callable Functions with sensitive or AI-backed operations now
/// set `enforceAppCheck: true`; ingestion callables remain claim-authenticated
/// because the field gateway is a separately registered principal. Firestore
/// and Storage enforcement is still a deliberate Console rollout step.
/// **must not be flipped until every real client (this app, on every
/// platform it ships to) is already sending valid App Check tokens**,
/// or existing installs will suddenly start failing every Firebase call.
/// Registering this app with each attestation provider (Play Integrity
/// in Google Play Console, App Attest/DeviceCheck in Apple Developer
/// account, reCAPTCHA Enterprise site key in Google Cloud Console, and
/// registering debug tokens for development devices) is manual Console
/// work outside what this codebase can perform — documented in
/// DECISIONS.md alongside this function.
Future<void>? _activation;

/// Activate App Check at most once per Dart isolate.
///
/// FlutterFire's web plugin keeps a singleton JS App Check instance. A
/// second bootstrap/lifecycle call with a newly-created provider object can
/// therefore report `already-initialized` even when the first activation is
/// valid. Sharing the in-flight future makes startup and resume paths safe.
Future<void> activateAppCheck() {
  return _activation ??= _activateAppCheck();
}

Future<void> _activateAppCheck() async {
  const recaptchaSiteKey = String.fromEnvironment('RECAPTCHA_V3_SITE_KEY');

  // Firebase App Check rejects a web activation with a null provider. Keep
  // local/preview web builds usable until the production reCAPTCHA key is
  // supplied, while making the missing launch configuration explicit.
  if (kIsWeb && recaptchaSiteKey.isEmpty) {
    debugPrint(
      'App Check: no RECAPTCHA_V3_SITE_KEY supplied — Web App Check is inactive. '
      'Pass --dart-define=RECAPTCHA_V3_SITE_KEY=<key> to enable it.',
    );
    return;
  }

  try {
    await FirebaseAppCheck.instance.activate(
      providerAndroid: kDebugMode
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
      providerApple: kDebugMode
          ? const AppleDebugProvider()
          : const AppleAppAttestProvider(),
      // ignore: deprecated_member_use
      // Firebase App Check now requires the Fraud Defense (reCAPTCHA
      // Enterprise) provider for newly registered web apps. The key is still
      // the public site key; no secret is shipped to clients.
      providerWeb: recaptchaSiteKey.isEmpty
          ? null
          : ReCaptchaEnterpriseProvider(recaptchaSiteKey),
    );
  } catch (error, stackTrace) {
    // Matches bootstrap()'s own Firebase.initializeApp guard: a failure
    // here — e.g. this app isn't registered with a provider yet — must
    // never block app launch. Enforced callables will reject that request
    // until the platform registration/build configuration is corrected.
    debugPrint('FirebaseAppCheck.activate failed: $error');
    debugPrintStack(stackTrace: stackTrace);
  }
}
