# Vikzar release runbook

This is the production checklist for `vikzar-prod`. Never place provider
credential values in Git, Flutter `--dart-define` values, or client code.

## 1. Required services and secrets

Firebase Secret Manager owns the server-only values. Verify the names (never
read or print the values) before a release:

- `GEMINI_API_KEY` — production RAZ generation and visual artifacts.
- `SARVAM_EMBED_API_KEY` and `SARVAM_TTS_API_KEY` — RAZ voice session/TTS.
- `SUPERMEMORY_API_KEY` — episodic memory, only when
  `RAZ_SUPERMEMORY_ENABLED=true` is intentionally enabled.
- `FI_API_KEY` and `FI_SECRET_KEY` — Future AGI Observe traces.

`SARVAM_LLM_API_KEY` is intentionally not required by the default Gemini
route. Enable the opt-in Sarvam provider only after binding it as a callable
secret and validating its budget/quality. The current provider uses Sarvam's
v2 chat endpoint and defaults to `sarvam-105b-conversations`.

## 2. App Check rollout

Register Android (Play Integrity), iOS/macOS (App Attest/DeviceCheck), and
Web (reCAPTCHA Enterprise) in Firebase App Check. Register debug tokens only for local
development. Build web with:

```bash
flutter build web --release \
  --dart-define=RECAPTCHA_V3_SITE_KEY='<public-enterprise-site-key>'
```

Sensitive Player/Coach/RAZ callables already enforce App Check. The laptop
ingestion callables use a dedicated Firebase Auth account with `ingestor`,
`orgId`, and `teamIds` custom claims instead of mobile attestation.

## 3. Release checks

Run from the app repository:

```bash
flutter pub get
flutter analyze
flutter test
flutter build web --release
cd functions
npm ci
npm run build
npm run lint
npm test -- --runInBand
npm audit --omit=dev --audit-level=high
```

Run from `vikzar-ai`:

```bash
python -m pytest -q
python -m pip check
```

For a Play/App Store candidate, restore the ignored Android upload keystore
and `android/key.properties` through the secure release system, then require
real signing explicitly:

```bash
REQUIRE_RELEASE_SIGNING=true flutter build appbundle --release
```

Without that flag, a local checkout can produce a debug-signed release APK for
iteration only; it must not be uploaded to Google Play.

The Firestore emulator integration test exercises five players concurrently:

```bash
FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 \
GCLOUD_PROJECT=vikzar-prod \
npm test -- --runInBand test/integration/squadCapture.test.ts
```

## 4. Deploy and smoke test

```bash
firebase deploy --only firestore:rules,firestore:indexes,functions,hosting \
  --project vikzar-prod
curl -I https://vikzar-prod.web.app/
```

Confirm Hosting returns `X-Content-Type-Options`, `X-Frame-Options`, HSTS,
`Referrer-Policy`, and `Permissions-Policy`. Then perform one real coach
invite, one player redemption, one coach-only RAZ request, and a five-player
live capture. Verify the coach sees five independent cards and RAZ's live
readout names only the active squad.

## 5. AI quality and privacy gate

Future AGI Observe receives timing/provider metadata only; RAZ input/output
and error details are hidden and PII redaction is enabled. Before enabling a
new model or prompt, create a small golden set covering player safety, coach
scope, grounded metrics, prompt injection, PII, and voice read-aloud. Run it
in CI and set a release threshold. Supermemory namespaces must remain scoped
to `athlete_<uid>` or `team_<teamId>`; never use a global container tag.

## 6. Rollback

Keep the previous Firebase Hosting release and Functions revision available.
If a smoke test fails, roll back Hosting first, disable the changed feature
flag (especially Supermemory), then roll back Functions. Do not delete data or
rotate secrets as a first response; preserve logs and Future AGI trace IDs for
investigation.
