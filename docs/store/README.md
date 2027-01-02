# Google Play release

The one checklist for putting Siege Stack on Google Play. Everything to paste or upload is in this folder.

- [listing.md](listing.md): store text, category, tags, contact details, "What's new"
- [app-content.md](app-content.md): answers for every declaration, with the reason for each
- [graphics/](graphics): icon, feature graphic, phone screenshots
- [play-upload.md](play-upload.md): automatic upload to internal testing, setup and use
- [video-shot-list.md](video-shot-list.md): plan for an optional 30-second video

| | |
| --- | --- |
| Package | `com.redbrickdev.siegestack` (fixed for good by the first upload) |
| First Play version | 1.9.2, version code 10902 |
| File to upload | `siege-stack-v1.9.2.aab` from the [v1.9.2 release](https://github.com/nikhil914/siege-stack/releases/tag/v1.9.2) |

1.9.1 has a signed bundle too, but no privacy policy link inside the game, which Play requires. Don't use it for the first upload.

## 1. Build the bundle

- [x] Upload key made and stored as Actions secrets. The build reads `RELEASE_KEYSTORE_BASE64`, `RELEASE_KEYSTORE_PASSWORD` and `RELEASE_KEY_ALIAS`. It signs the key with the keystore password, so `RELEASE_KEY_PASSWORD` is not used.
- [ ] Back up the keystore file and its password somewhere outside GitHub. Secrets can't be read back.
- [ ] Actions > **Release** > **Run workflow** on `main`, tag `v1.9.2`. It adds the `.aab` to the GitHub release.

## 2. Set up the app in Play Console

- [ ] **Create app.** Name from [listing.md](listing.md), English (United States), Game, Free. Creating the app also registers the package name to your account.
- [ ] **App content.** Go through [app-content.md](app-content.md) from top to bottom. Read the target audience part before answering it.
- [ ] **Store settings.** Category, tags, contact email and website from [listing.md](listing.md).
- [ ] **Main store listing.** Name, short and full description from [listing.md](listing.md). From [graphics/](graphics): `icon-512.png`, `feature-graphic.png`, then `screenshot-1` to `screenshot-6` in order.
- [ ] **Countries.** Pick where the test and the release are available.

## 3. Closed test

Needed only for a personal developer account created after 13 November 2023. With any other account, skip to step 4.

- [ ] Testing > Closed testing > create a track and upload the `.aab`. Accept Play App Signing. This first upload ties the app to your upload key.
- [ ] Paste "What's new" from [listing.md](listing.md) and roll out.
- [ ] Add testers and send them the opt-in link. Ask at least 15 people, so that 12 stay.
- [ ] Keep at least 12 testers opted in for 14 days in a row. Anyone who leaves and rejoins starts again. Internal testing does not count.
- [ ] Ask testers to play and write down what they say. The application asks how they used the game and what you changed.
- [ ] Dashboard > **Apply for production access**. Google usually answers within 7 days.

## 4. Production

- [ ] Production > Create new release, with the latest `.aab` and "What's new", then send it for review.

## Every later upload

1. Raise `config/version` in `project.godot`. In `export_presets.cfg` set `version/code` in both presets and `version/name` in the Android preset. The code comes from the name: 1.9.2 is 10902. A unit test fails if they don't match, and Play refuses a code it has already seen.
2. Add `docs/release-notes/v<version>.md`, merge, and run Release with the new tag. A tag can be used only once. Once [play-upload.md](play-upload.md) is set up, this also sends the bundle to internal testing.
3. If the update adds network access, ads, analytics or purchases, first update [app-content.md](app-content.md), the Data safety form and the privacy policy.

### In-app updates

The game offers a newer Play version on its title screen (`kit/play_updater.gd`, `native/app_update`). Players see it only once they have a version that contains it.

`inAppUpdatePriority` decides how pushy it is: 0 to 3 downloads in the background, 4 or 5 opens Google's full-screen update. It is set per release through the Play Developer API (`Edits.tracks.releases`), not in Play Console, can't be changed after rollout, and is 0 by default.

To test, use internal testing or internal app sharing. A sideloaded APK never sees an update.

1. Install an older build that has the prompt from Play.
2. Publish a build with a higher version code, signed the same way, to the same track.
3. Open the old build and try Update, Later, closing Google's dialog, no connection, and closing the game mid-download.

## Building on your own PC

```sh
# needs JDK 17 in JAVA_HOME and the SDK in ANDROID_HOME, also for the in-app update bridge
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=/path/to/upload.jks
export GODOT_ANDROID_KEYSTORE_RELEASE_USER=<key alias>
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=<keystore password>
GODOT=~/godot/godot tools/build_release.sh      # tests, then build/siege-stack.aab
```

`PLAY_BUILD=check tools/build_release.sh` tests the export with a throwaway key and deletes the result.

## Play rules, checked 22 December 2026

| Rule | Siege Stack | Source |
| --- | --- | --- |
| New apps target Android 16 (API 36) since 31 August 2026 | targets 36 | [Target API level](https://support.google.com/googleplay/android-developer/answer/11926878) |
| Native code supports 16 KB memory pages | the 64-bit libraries in the 1.9.1 bundle are aligned to 16 KB; 1.9.2 uses the same engine | [Page sizes](https://developer.android.com/guide/practices/page-sizes) |
| Privacy policy in Play Console and inside the app | Settings > Privacy policy, from 1.9.2 | [User data policy](https://support.google.com/googleplay/android-developer/answer/10144311) |
| Data safety form, even when nothing is collected | answers ready | [Data safety](https://support.google.com/googleplay/android-developer/answer/10787469) |
| Icon 512 x 512, 32-bit PNG, full square | done | [Icon design](https://developer.android.com/google-play/resources/icon-design-specifications) |
| Feature graphic 1024 x 500 and 2 to 8 screenshots, no alpha | done | [Preview assets](https://support.google.com/googleplay/android-developer/answer/9866151) |
| 12 testers for 14 days on newer personal accounts | step 3 | [Testing requirements](https://support.google.com/googleplay/android-developer/answer/14151465) |
| Package name registered to a verified developer | automatic when the app is created | [Developer verification](https://developer.android.com/developer-verification/guides/google-play-console) |
