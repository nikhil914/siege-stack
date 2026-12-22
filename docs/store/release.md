# Release checklist

## Before the first build

- [x] Package name: `com.redbrickdev.siegestack` (Android Play preset). It cannot change after the first upload.
- [x] Android Play preset: Gradle build, Android App Bundle, target SDK 36, adaptive icons from `icon/`.
- [x] Version name and code both come from `config/version` in `project.godot`.
- [x] Privacy policy page is live: https://nikhil914.github.io/siege-stack/privacy/
- [ ] Create the upload key and add the three `RELEASE_*` secrets (see [README.md](README.md)).
- [ ] Build the bundle: Actions > Release > Run workflow with the tag `v1.9.1`, after the secrets are in, or `tools/build_release.sh` locally.

## What the build declares

- Target SDK 36 (Android 16), the Play requirement for new apps since 31 August 2026.
- Permissions: vibration only. No internet permission.
- Android backup of app data is off.
- No ads, analytics, crash reporting or other SDKs. To add any, list the options first and update the privacy policy and Data safety form before shipping.

## Play Console

- [ ] Create the app: Siege Stack: Tower Cannon, game, free.
- [ ] Store listing from [listing.md](listing.md), with the graphics in [graphics/](graphics).
- [ ] Privacy policy URL: https://nikhil914.github.io/siege-stack/privacy/
- [ ] Data safety: no data collected, no data shared.
- [ ] Ads: no ads.
- [ ] Target audience: 13 and over.
- [ ] Content rating questionnaire, answers in [app-content.md](app-content.md).
- [ ] App access: no login needed.

## Closed test (personal accounts made after 13 November 2023)

- [ ] Recruit at least 15 testers so 12 stay opted in.
- [ ] Upload the bundle to the closed testing track. Ship the best build on day 1 and leave it alone.
- [ ] Keep at least 12 testers opted in for 14 days in a row. Internal testing does not count.
- [ ] Ask testers to actually play; reviewers check engagement.
- [ ] After 14 days, apply for production access and answer the questions about the test.

## Every later upload

- [ ] Bump `config/version` (and `version/code` of the Android preset for the APK), add `docs/release-notes/v<version>.md`, run the Release workflow with the tag.
- [ ] Upload the `.aab` from the release to Play.
