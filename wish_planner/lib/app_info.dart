/// Version shown in the app. Release builds pass it with
/// `--dart-define=APP_VERSION=1.2.3`.
const String appVersion = String.fromEnvironment(
  'APP_VERSION',
  defaultValue: 'dev',
);
