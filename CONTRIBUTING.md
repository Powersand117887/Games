# Contributing

Thanks for helping. Bug reports, ideas and pull requests are all welcome.

## Reporting bugs and asking for features

Use the [issue forms](https://github.com/powersand117887/games/issues/new/choose).
For a bug, say which version you have (*Settings*, at the bottom), what you
did, and what you expected. A screenshot helps a lot.

Please don't paste a full backup into an issue unless you're happy for it to
be public.

## Working on Wish Planner

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.50 or newer
and, to build the APK, JDK 21 and the Android SDK.

```sh
cd wish_planner
flutter pub get
flutter run            # on a phone or emulator
flutter test           # unit, widget and layout tests
```

Before you open a pull request, run the same checks CI does:

```sh
dart format lib test
flutter analyze
flutter test
```

### Ground rules

- **No network access, ever.** The app must not request the internet
  permission or any other network permission. CI checks the built APK and
  fails if one appears. No analytics, ads or crash-reporting SDKs.
- **Keep the math tested.** Anything in `lib/model/` needs tests in
  `test/`. Odds changes should still agree with the Monte Carlo check in
  `test/model_test.dart`.
- **Small phones too.** `test/layout_test.dart` renders every page on a
  360 dp wide phone at 1.3× text. Keep it passing.
- **Plain words in the UI.** Short sentences, no jargon a player wouldn't use.

### Releasing

Maintainers bump `version:` in `wish_planner/pubspec.yaml`, add
`wish_planner/release_notes/vX.Y.Z.md` and a `CHANGELOG.md` entry, and push.
The release workflow builds, signs and publishes the APK.

## License

By contributing you agree that your contribution is released into the public
domain under the [Unlicense](LICENSE), like the rest of the project.
