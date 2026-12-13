<div align="center">

<img src="Brand/banner.jpg" alt="Loglet" width="100%">

**Your money, simply logged.**

Native, private and offline-first manual budget tracker for iPhone.

[![iOS](https://img.shields.io/badge/iOS-17%2B-000000?logo=apple&logoColor=white)](https://www.apple.com/ios/)
[![SwiftUI](https://img.shields.io/badge/SwiftUI-Native-F05138?logo=swift&logoColor=white)](https://developer.apple.com/swiftui/)
[![Version](https://img.shields.io/github/v/release/2xytalha/Loglet?color=216e4f&label=release)](https://github.com/2xytalha/Loglet/releases)
[![Build](https://github.com/2xytalha/Loglet/actions/workflows/build.yml/badge.svg)](https://github.com/2xytalha/Loglet/actions/workflows/build.yml)

[**Download IPA**](https://github.com/2xytalha/Loglet/releases/latest) · [Changelog](CHANGELOG.md) · [Türkçe](README.tr.md)

</div>

## Overview

Loglet helps you understand where your money goes without linking a bank account. Set a budget and payday, log your income and expenses, plan upcoming payments and review your spending.

**Free, open source, with no ads, accounts, subscriptions or analytics.**

| 12 languages | 9 accent themes | Offline-first |
| :---: | :---: | :---: |
| Switch inside the app | System, light or dark | Financial records stay on your device |

## How it works

| Step | Action |
| :--- | :--- |
| Set a budget | Choose your monthly budget, currency and cycle day. |
| Log a transaction | Enter an amount, category and optional note, place, tags or receipt. |
| Review spending | See remaining budget, daily allowance, history and charts. |
| Plan ahead | Manage wallets, recurring payments, installments, debts and savings goals. |
| Back up | Export JSON for full ledger restore or CSV for transaction transfer. |

## Features

| | |
| :--- | :--- |
| **Budget & daily tracking** <br> Payday-based cycles, daily allowance, no-spend goal, quick entries and savings insights. | **Transactions** <br> Custom categories, tags, favorites, receipts, offline OCR, manual places, refunds, split expenses, bulk actions and recently deleted. |
| **Plan your finances** <br> Wallets, recurring payments, subscriptions, installments, goals, debts, category limits, rollover, wishlist and cancellation simulator. | **Reports** <br> Spending charts, calendar, heatmap, comparisons, custom periods, estimates, top expenses, PDF export and Wrapped. |
| **Privacy & backups** <br> Local SwiftData storage, JSON/CSV transfer, local snapshots, optional biometric lock and privacy cover. | **Made for iPhone** <br> Native SwiftUI, iOS 26 Liquid Glass where supported, 9 accents, light/dark mode, haptics, 12 languages and Arabic RTL. |

### Nine accent themes

`Green` · `Blue` · `Purple` · `Orange` · `Pink` · `Ocean` · `Midnight` · `Sunset` · `Lavender`

## Languages

| | | |
| :--- | :--- | :--- |
| 🇹🇷 Türkçe | 🇬🇧 English | 🇨🇳 简体中文 |
| 🇯🇵 日本語 | 🇸🇦 العربية | 🇩🇪 Deutsch |
| 🇪🇸 Español | 🇵🇹 Português | 🇫🇷 Français |
| 🇮🇹 Italiano | 🇰🇷 한국어 | 🇷🇺 Русский |

## Sideloading

Requires iOS 17 or later and [AltStore Classic](https://altstore.io/) or [SideStore](https://sidestore.io/).

### Add the shared source

Open **Sources → +** and add the shared **2xytalha** source. Loglet is eligible for the catalog from v1.5.2, once its verified IPA is published and the catalog refresh completes.

```text
https://raw.githubusercontent.com/2xytalha/my-webpage/main/sideload/source.json
```

[Shared source file](https://raw.githubusercontent.com/2xytalha/my-webpage/main/sideload/source.json) · [Catalog information](https://github.com/2xytalha/my-webpage/tree/main/sideload)

The shared source is not for AltStore PAL.

### Install the IPA manually

1. Download the latest `Loglet-v<version>-unsigned.ipa` from [Releases](https://github.com/2xytalha/Loglet/releases).
2. In AltStore Classic or SideStore, open **My Apps → +** and choose the file.
3. Keep the same bundle identifier (`com.talhaates.loglet`) and compatible signing identity when updating.

The IPA must be signed before installation. v1.0–1.1 used a different bundle identifier; export JSON before moving from those versions.

## Backups

- JSON includes the financial ledger, in-ledger settings, planning data and receipt attachments. Restore from onboarding or **Settings → Data → Import file**; review the backup before replacing records.
- CSV merges transaction IDs without duplicating existing records; receipt attachments, planning data and other metadata are not included.
- Keep an external JSON copy before uninstalling. Local snapshots remain inside the app sandbox. A full restore preserves a local copy of the previous stored ledger first.

Currency changes do not convert amounts. Forecasts and savings estimates are informational. OCR suggestions need review. Weekly notifications reflect the most recent app session.

## Build from source

On macOS with Xcode 26 or later:

```bash
git clone https://github.com/2xytalha/Loglet.git
cd Loglet
bash Scripts/prepare-brand.sh
swift test
open Loglet.xcodeproj
```

Select your signing team to run on a physical iPhone. The [GitHub Actions workflow](.github/workflows/build.yml) tests the financial core and builds a single unsigned arm64 device IPA. No simulator IPA is produced. Developer avatar is bundled during CI.

## Privacy

Loglet has no developer-operated backend and does not connect to a bank. Financial data is stored on-device. The manual update check contacts GitHub without sending ledger data. Notification and authentication permissions are optional.

## Feedback

Use [GitHub Issues](https://github.com/2xytalha/Loglet/issues) with your app/iOS version and steps to reproduce. Do not include private financial records or credentials.

## Developer

**Talha Ateş**

[GitHub](https://github.com/2xytalha) · [Website](https://talhaates.qd.je) · [MIT license](LICENSE)

---

<div align="center">No ads. No subscriptions. Just code.</div>

### Motion

Native spring motion inspired by D3 Motion Pro, using SwiftUI only. System Reduce Motion is respected; no JavaScript runtime or motion dependency is included.
