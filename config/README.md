# Firebase Native Configuration Directory

Place your Firebase Console native config files in this directory when provisioning production analytics, crashlytics, and FCM push notifications:

- `google-services.json` (Android — package `pro.ecosy.spend`)
- `GoogleService-Info.plist` (iOS — bundle identifier `pro.ecosy.spend`)

Both files are git-ignored by default. `app.config.ts` automatically detects them when present and safely omits them when absent so local development and unit tests never fail.
