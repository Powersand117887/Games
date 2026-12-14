<div align="center">

<img src=".github/assets/banner.png" alt="Wish Planner: pity, odds and primogem planner for Genshin Impact" width="100%">

# Games

**Small, free tools for the games I play.**<br>
Everything here runs on your own device: no accounts, no ads, no tracking, no in-app purchases.

[![Build](https://github.com/powersand117887/games/actions/workflows/build.yml/badge.svg)](https://github.com/powersand117887/games/actions/workflows/build.yml)
[![Latest release](https://img.shields.io/github/v/release/powersand117887/games?label=release&color=f2c66b)](https://github.com/powersand117887/games/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/powersand117887/games/total?color=8fd3ff)](https://github.com/powersand117887/games/releases)
[![Platform](https://img.shields.io/badge/platform-Android%207%2B-7be0a6)](#install)
[![License: Unlicense](https://img.shields.io/badge/license-Unlicense-b98af5)](LICENSE)

[**Download**](https://github.com/powersand117887/games/releases/latest) ·
[Features](#wish-planner) ·
[Privacy](wish_planner/PRIVACY.md) ·
[Changelog](wish_planner/CHANGELOG.md) ·
[Contributing](CONTRIBUTING.md)

</div>

---

## The tools

| | Tool | What it does | Platform | Get it |
| :-: | --- | --- | --- | --- |
| <img src="wish_planner/branding/icon-512.png" width="40" alt=""> | [**Wish Planner**](wish_planner) | Pity tracker, exact wish odds, daily primogem diary and savings planner for Genshin Impact | Android | [Latest APK](https://github.com/powersand117887/games/releases/latest) |

More to come.

## Wish Planner

How many primogems until soft pity? What are my odds with what I have? How
much will I have saved when the banner I want comes out? Wish Planner answers
all three, offline.

<p align="center">
  <img src="wish_planner/docs/screenshots/pity.webp" width="19%" alt="Pity ring">
  <img src="wish_planner/docs/screenshots/primos.webp" width="19%" alt="Primogem diary">
  <img src="wish_planner/docs/screenshots/add-today.webp" width="19%" alt="Adding today's primogems">
  <img src="wish_planner/docs/screenshots/odds.webp" width="19%" alt="Odds curve">
  <img src="wish_planner/docs/screenshots/savings.webp" width="19%" alt="Savings timeline">
</p>

| | |
| --- | --- |
| 🎯 **Pity tracking** | Pity ring for the character and weapon banners, with soft pity, 50/50 and guarantee, Capturing Radiance and the Epitomized Path. Log pulls with +1 / +10, with undo. |
| 💎 **Primogem diary** | Enter what you earned today and see your new total next to yesterday's, the change, a 14-day chart, your weekly total and your streak. |
| 📈 **Exact odds** | Chances for C0–C6 and R1–R5, worked out over every possible run of pulls, not guessed from a simulation. |
| 🗓️ **Savings planner** | Commissions, Welkin, Abyss and Theater resets up to banner day, and your odds once you get there. |
| ✨ **Made to enjoy** | Night-sky theme, seven element colours, shooting stars, haptics and a picture of who you're saving for. |
| 🔒 **Private by design** | No internet permission at all. CI fails the build if one ever sneaks in. |

Full details are in the [Wish Planner README](wish_planner/README.md).

## Install

1. On your Android phone, open the [**latest release**](https://github.com/powersand117887/games/releases/latest).
2. Download `wish-planner-vX.Y.Z.apk`.
3. Open it and allow installs from your browser when Android asks (only the first time).

Each release lists the APK's SHA-256 so you can check the download.

## How it's built

```
games/
├── wish_planner/          Flutter app (Android)
│   ├── lib/model/         Gacha math, budgets, income, primogem diary: pure Dart, fully tested
│   ├── lib/state/         App state and on-device storage
│   ├── lib/ui/            Pages, sheets, charts and the night-sky theme
│   ├── test/              Unit, widget and small-phone layout tests
│   └── release_notes/     One file per version, used as the release text
└── .github/workflows/
    ├── build.yml          Format, analyze, test, build and privacy check on every push
    └── release.yml        Builds, signs and publishes a release when the version changes
```

Releases are built by GitHub Actions and published straight to
[Releases](https://github.com/powersand117887/games/releases). Nothing is
stored as an Actions artifact.

## Contributing

Bug reports, ideas and pull requests are welcome. See
[CONTRIBUTING.md](CONTRIBUTING.md). For security issues, see
[SECURITY.md](SECURITY.md).

## License

Public domain under the [Unlicense](LICENSE): take the code, change it, ship
it, sell it. No credit needed. The bundled fonts (Cinzel and Nunito) are
under the SIL Open Font License, which also allows all of that.

<sub>These are fan-made tools, not affiliated with or endorsed by HoYoverse.
Genshin Impact is a trademark of its owner.</sub>
