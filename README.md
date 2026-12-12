<div align="center">

<img src="Brand/banner.svg" alt="Loglet — Your money, simply logged" width="100%">

**A private, offline-first manual budget tracker for iPhone.**

[English](README.md) · [Türkçe](README.tr.md) · [Release notes](RELEASE_NOTES.md)

</div>

## Overview

Loglet is built for people who want to understand their spending without connecting a bank, creating an account, seeing ads, or paying a subscription. No backend, analytics or third-party SDKs.

## Features

- Remaining budget, spending and daily allowance at a glance.
- Quick manual expense and extra-income entry, eight categories, optional note and date.
- Searchable transaction history, editing, swipe to delete and undo of the most recent deletion.
- Payday-based cycles (days 1–31; shorter months use the last day).
- Daily bar chart and category breakdown for past and current cycles.
- Local SwiftData storage; full JSON backup and restore; CSV entry export and duplicate-ID-safe import.
- Display currency, system/light/dark appearance, in-app language selection, amount hiding on dashboard, history and reports.
- 12 languages: English, Turkish, German, French, Spanish, Italian, Portuguese, Russian, Simplified Chinese, Japanese, Korean and Arabic (RTL layout).

## Build and install

Open `Loglet.xcodeproj` in Xcode 26 (or newer). Deployment target: iOS 17. Select a signing team and run on an iPhone or simulator. The project has no external dependencies. `swift test` runs the standalone financial core tests on Linux or macOS.

The [GitHub Actions workflow](.github/workflows/build.yml) builds a simulator app and a single unsigned arm64 device IPA; a matching `v1.0.0` tag publishes the IPA as a GitHub Release after a successful build. **No IPA or release has been produced or verified for this delivery.** Sideloading requires signing with AltStore Classic, SideStore or a compatible signing method.

Shared [2xytalha AltStore/SideStore source](https://raw.githubusercontent.com/2xytalha/my-webpage/main/sideload/source.json). Loglet is not yet registered in the catalog; registration should happen only after a real downloadable release exists.

## Data and privacy

The app does not connect to a bank or send data to a developer-operated server. Data is stored locally in SwiftData. JSON restores the entire ledger and settings, replacing current data after confirmation; CSV transfers transactions only and merges new IDs. CSV uses `id,date,amount,category,note,kind`, ISO 8601 dates and dot-decimal amounts. Import a backup only from a trusted source. Keep a backup before deleting the app or restoring data. Currency changes only the display denomination, without conversion; changing the budget/cycle setting applies to the historical report boundaries too. Amount hiding is a display feature, not an authentication lock.

## Development status

Core unit tests run locally; Xcode compilation, device interaction, real-device persistence, accessibility, RTL layout and translations still need Apple-platform verification. Recurring bills, installments, widgets, Shortcuts, rollover, multi-wallets, custom categories, biometric lock and notifications are future enhancements, not included in this MVP.

## License

MIT (chosen as a proposed default for this new project). © 2026 Talha Ateş.

[Developer: 2xytalha](https://github.com/2xytalha)

**No ads. No subscriptions. Just code.**

## 1.1 planning tools

Recurring transactions, installments, wallets, savings and debt, category limits, optional rollover, calendar, calculator, analytics and PDF exports. Demo mode is temporary and does not change your real ledger. CSV remains transaction-only; JSON backs up planning data.

### Migration to 1.2

The bundle identifier is now `com.talhaates.loglet`. Export JSON from the old app and import it in the new one. Local receipt attachments are included in JSON, not CSV. Weekly summaries are scheduled from the most recent app session.

### 1.3.0

Redesigned dashboard, language direction reset, named category colors, offline savings insights, wishlist, budget/payday countdown, themes, reduced-motion-aware counters, haptics switch, quick entries, subscription savings simulation, interactive daily chart, top ten expenses, local backup reminders, manual GitHub update check and release history. The update check is opt-in and sends no financial data.

### 1.4.0

Optional transaction places are stored locally and included in JSON and CSV. The developer avatar is bundled by CI (no runtime network request). Source builds without the avatar show initials.
