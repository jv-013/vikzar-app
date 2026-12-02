// Custom Flutter web bootstrap.
//
// The version query on main.dart.js is intentional: Firebase Hosting may
// retain an older immutable JavaScript response in a browser cache during a
// release. Bump this value whenever the web bundle changes so existing users
// fetch the new runtime immediately.
{{flutter_js}}
{{flutter_build_config}}

// Override Flutter's generated entrypoint path with the release cache key.
_flutter.buildConfig.builds[0].mainJsPath = 'main.dart.js?v=1.0.0+7';

_flutter.loader.load({
  serviceWorkerSettings: {
    serviceWorkerVersion: {{flutter_service_worker_version}},
  },
});
