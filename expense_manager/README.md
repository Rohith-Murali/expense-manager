# Expense Manager

The Flutter app provides login and account registration against the existing
Expense Manager API, plus a sample signed-in landing page. Use Chrome for
development and testing, then run the same app on Android for deployment.

## Run in Chrome

Start the backend, then run from this directory:

```shell
flutter run -d chrome
```

Chrome uses `http://localhost:5000/api` by default. Android emulators use
`http://10.0.2.2:5000/api`. To use another API host (for example, a physical
Android device on the same network), pass its API root:

```shell
flutter run --dart-define=API_BASE_URL=http://<host>:5000/api
```

The Android manifest allows cleartext traffic for local HTTP development. Use
HTTPS and disable cleartext traffic for production builds.
