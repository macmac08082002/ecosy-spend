# Ecosy Spend (`pro.ecosy.spend`)

**Flagship Mobile App #1 — Ecosy Studio (VektorZero Labs)**  
Offline-first 3-second expense ledger & recurring bill / free-trial radar built with **React Native + Expo (TypeScript strict, `expo-router`, `expo-sqlite`, `lucide-react-native`)**.

---

## Core Architecture & Production Guardrails

- **Zero-Float Financial Precision (`src/core/money.ts`):** Every currency amount is stored and aggregated strictly in integer minor units (`VND`, `JPY`, `KRW` = 0 decimals; `USD`, `EUR`, `GBP`, `SGD`, `AUD`, `CAD` = 2 decimals). The 3-second calculator keypad uses an exact `BigInt` rational recursive-descent parser (zero `eval()`).
- **Offline-First SQLite (`src/db/schema.ts`, `src/db/repository.ts`):** 5 core tables (`wallets`, `categories`, `transactions`, `recurring_bills`, `fx_rates_cache`) + `app_settings` in WAL mode with foreign keys enabled and offline FX triangulation (`https://api.ecosy.pro/v1/spend/fx`).
- **Editorial Studio UI (`src/theme/tokens.ts`, `app/`):** Warm Paper Light (`#F8F7F4`, `#0F766E`) + Obsidian Ink Dark (`#0B0D10`, `#2DD4BF`), `tabular-nums` everywhere, 100% `lucide-react-native` (`strokeWidth={1.75}`), **0 decorative emojis**.
- **7 Complete Screens:**
  1. `S1` (`app/onboarding.tsx`) — 20-Second Zero-Login Value Onboarding (instant annual fixed burn preview).
  2. `S2` (`app/(tabs)/index.tsx`) — Home / Today Ledger (Safe-to-Spend hero card, daily pace, amber bill strip, grouped timeline, floating `+`).
  3. `S3` (`app/quick-log.tsx`) — 3-Second Quick-Log Calculator Sheet (**zero ads**, `000`/`.` adaptive keypad, haptic taps).
  4. `S4` (`app/(tabs)/bills.tsx`) — Recurring Bills & Free-Trial Radar (Monthly/Annual burn, Free Trials priority section, 20-service VN/Global catalog).
  5. `S5` (`app/(tabs)/insights.tsx`) — Insights & Category Budgets (flat SVG donut, 6-month trend bars, budget envelopes, Rewarded Ad 24h export unlock).
  6. `S6` (`app/paywall.tsx`) — Ecosy Pro Paywall (Obsidian editorial showcase, Lifetime/Annual/Monthly, Apple 3.1.2 Restore/Terms/Privacy footer).
  7. `S7` (`app/(tabs)/settings.tsx`) — Settings, 100% Local JSON/CSV Backup, Face ID Lock, Quiet Hours (`22:00–07:30`), UMP Ad Privacy Options.
- **Store Policy Ready (`app.config.ts`, `src/config/env.ts`, `src/services/`):**
  - Android `targetSdkVersion: 36` & `compileSdkVersion: 36` (Google Play 2026 mandatory Android 16).
  - iOS `privacyManifests` (`CA92.1`, `C617.1`, `35F9.1`, `E174.1` preventing `ITMS-91053`) + `NSUserTrackingUsageDescription` (ATT) + `NSFaceIDUsageDescription`.
  - AdMob strictly defaults to **Google Official Test Ad Unit IDs** (`ca-app-pub-3940256099942544/...`) until `EXPO_PUBLIC_APP_ENV=production` and live unit IDs are supplied via `.env`.
  - Firebase (`config/google-services.json`, `config/GoogleService-Info.plist`) and RevenueCat keys attach automatically without crashing local dev builds when absent.

---

## Run on a Real Android Device via USB (3 Commands)

> Prerequisites on Windows: JDK 17 (Temurin) + Android SDK Platform Tools (`adb devices` shows your USB-debugging phone).

```powershell
# 1. Install dependencies & configure environment (uses Google Official Test Ad Units by default)
npm install && copy .env.example .env

# 2. Verify TypeScript strict types & financial/SQLite/anti-emoji test suite
npx tsc --noEmit && npm test

# 3. Compile & install Development Build directly onto your USB-connected Android phone
npx expo run:android --device
```

---

## Build & Ship iOS TestFlight (From Windows via EAS Cloud)

> No local macOS/Xcode required. EAS handles Apple signing certificates, provisioning profiles, and `PrivacyInfo.xcprivacy`.

```powershell
# 1. Authenticate with Expo Application Services (once)
npx eas-cli login

# 2. Build signed iOS production .ipa (iOS 16.4+, Privacy Manifest included)
npx eas-cli build --platform ios --profile production

# 3. Submit directly to App Store Connect / TestFlight
npx eas-cli submit --platform ios --latest
```

---

## Verification & Compliance Gates

```powershell
# Strict TypeScript compilation (0 errors)
npx tsc --noEmit

# Full unit test suite (money precision, bills radar, i18n, real SQLite repo, services, anti-emoji lint)
npm test
```

Studio CLI Compliance Audit (run from repository root):

```powershell
.\.venv\Scripts\python.exe workspace\custom_clis\ecosy_studio_cli\cli.py ui-audit workspace\products\ecosy-spend --json
.\.venv\Scripts\python.exe workspace\custom_clis\ecosy_studio_cli\cli.py mobile-audit workspace\products\ecosy-spend --json
```
