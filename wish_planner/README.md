<div align="center">

<img src="branding/icon-512.png" width="96" alt="Wish Planner icon">

# Wish Planner

**An offline pity, odds and primogem planner for Genshin Impact, for Android.**

[![Latest release](https://img.shields.io/github/v/release/powersand117887/games?label=download&color=f2c66b)](https://github.com/powersand117887/games/releases/latest)
[![Build](https://github.com/powersand117887/games/actions/workflows/build.yml/badge.svg)](https://github.com/powersand117887/games/actions/workflows/build.yml)
[![Android 7+](https://img.shields.io/badge/Android-7%2B-7be0a6)](#install)
[![No internet permission](https://img.shields.io/badge/internet%20permission-none-8fd3ff)](PRIVACY.md)

</div>

It answers the questions you actually have before a banner: *how many
primogems until soft pity, what are my odds with what I have, and how much
will I have saved by the time the banner I want comes out?* And it keeps a
daily diary of your primogems, so you can see exactly how your stash grows.

**No internet permission. No ads. No accounts. No purchases. No tracking.**
The app cannot send anything anywhere, and CI fails the build if that ever
changes.

<p align="center">
  <img src="docs/screenshots/pity.webp" width="24%" alt="Pity gauge">
  <img src="docs/screenshots/primos.webp" width="24%" alt="Primogem diary">
  <img src="docs/screenshots/add-today.webp" width="24%" alt="Adding today's primogems">
  <img src="docs/screenshots/soft-pity.webp" width="24%" alt="Soft pity with the Pyro accent">
</p>
<p align="center">
  <img src="docs/screenshots/odds.webp" width="24%" alt="Odds curve">
  <img src="docs/screenshots/savings.webp" width="24%" alt="Savings timeline">
  <img src="docs/screenshots/settings.webp" width="24%" alt="Settings">
</p>

## Install

1. Open the [latest release](https://github.com/powersand117887/games/releases/latest) on your phone.
2. Download `wish-planner-vX.Y.Z.apk`.
3. Open it. Android will ask you to allow installs from your browser or
   files app the first time. Allow it, then install.

Updates install over the old version and keep your data. Each release lists
the APK's SHA-256 if you want to check the download.

## What it does

**Pity**
- A pity ring that fills to 90 (80 on the weapon banner), glows gold in soft
  pity, and shows how far your current wishes reach.
- 50/50 or guaranteed, the Capturing Radiance counter, and the Epitomized
  Path fate point.
- Log pulls with `+1` / `+10` (spends fates first, then primogems) and log
  5★s with how they turned out. Everything can be undone.
- Milestones: primogems still needed for soft pity, hard pity and the
  worst case for your featured 5★.

**Primogems** (new in 1.1)
- Tap **Add today** and enter what you earned: the sheet shows the day
  before, your total now and the new total as you type. Quick buttons for
  commissions (60), Welkin (90) and both (150).
- The day's total, how much you had the day before, the change and what you
  earned today, at a glance.
- A 14-day chart, your last-7-days total, daily average and streak.
- A diary of every day: closing total, earned, spent and where it started.
- **Set total** fixes your count without counting it as earned.

**Odds**
- Exact chances for C0 to C6 or R1 to R5, worked out over every possible
  run of pulls (not a random simulation), as a curve you can drag across.
- Average, 50%, 90% and worst-case cost, each with primogems still needed.

**Savings**
- Pick the banner date and see primogems pile up day by day: commissions,
  Welkin, Spiral Abyss (16th), Imaginarium Theater (1st) and anything else
  you expect.
- Your odds on that date.

**Look and feel**
- Night-sky theme with twinkling stars, shooting stars when you log pulls
  and a golden burst for a 5★. Off with one switch, and off automatically
  when your phone asks for reduced motion.
- Seven element accent colours, pure-black mode, haptics.
- An optional picture of who you are saving for, from your own gallery.

**Your data**
- Stored only on the phone. Android cloud backup is off on purpose.
- Copy a backup as text and restore it on any phone. Backups include the
  primogem diary. See [PRIVACY.md](PRIVACY.md).

## The math

Hard pity and base rates come from the game. The soft pity ramp is the
community model fitted to millions of recorded pulls: from pull 74 the 5★
rate rises about 6 points a pull on the character banner (from pull 63, 7
points, on the weapon banner). Capturing Radiance follows the community
model: lost 50/50s count up, won ones count down, and at 3 the next 50/50
is won. Starglitter refunds are counted conservatively (only the 4★ that
every 10 pulls guarantee).

The app's *How the math works* page explains every number, and
[`test/model_test.dart`](test/model_test.dart) checks the exact odds against
a Monte Carlo simulation.

## Build it yourself

Needs Flutter 3.50 or newer.

```sh
cd wish_planner
flutter test
flutter build apk --release
```

Without a signing key the release build uses the debug key, which is fine
for your own phone.

## Releases

Releases are automatic. Bump `version:` in `pubspec.yaml` and push to `main`
or a `claude/` branch; [`.github/workflows/release.yml`](../.github/workflows/release.yml)
then tests, builds and signs the APK and publishes it as a GitHub Release,
unless that version is already released. Pushing a tag like `v1.2.3` works
too. Release files are not Actions artifacts, so they do not use artifact
storage. Notes for a version go in `release_notes/v1.2.3.md`.

Signing uses four repository secrets: `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`,
`KEY_ALIAS` and `KEY_PASSWORD`. Keep the same key for every release, or
people cannot update without reinstalling. Forks without the secrets still
get a working APK, signed with a temporary key.

## Changes

See [CHANGELOG.md](CHANGELOG.md).

## License

Public domain ([Unlicense](../LICENSE)). Fonts: Cinzel and Nunito, SIL Open
Font License 1.1.

Wish Planner is a fan-made tool and is not affiliated with or endorsed by
HoYoverse. Genshin Impact is a trademark of its owner.
