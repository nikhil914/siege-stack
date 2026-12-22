# Google Play release

Everything needed to put Siege Stack on Google Play.

- [listing.md](listing.md): store listing text, category, contact, graphics list
- [app-content.md](app-content.md): privacy policy, data safety, content rating and audience answers
- [release.md](release.md): checklist from first build to production
- [video-shot-list.md](video-shot-list.md): 30-second store video plan
- [graphics/](graphics): icon, feature graphic, phone screenshots
- Privacy policy: https://nikhil914.github.io/siege-stack/privacy/

## The upload file

Play takes an Android App Bundle (`.aab`), built from the **Android Play** preset in `export_presets.cfg`: Gradle build, AAB, target SDK 36, package `com.redbrickdev.siegestack`. The **Android** preset still builds the sideload APK and is unchanged.

The first Play upload is **1.9.1**. The v1.9.0 tag already belongs to the sideload APK published before the bundle existed, and a tag can only be used once.

From GitHub: add the upload key secrets first (below), then Actions > **Release** > **Run workflow** on `main` with the tag, `v1.9.1` (it must match `config/version`). Without the secrets the run publishes a debug APK under that tag, and the bundle then needs a new version. The run builds the APK as before and also the bundle. With the upload key set, `siege-stack-v<version>.aab` is attached to the GitHub release next to the APK. Upload that file to Play. Without the key the run only checks that the bundle export works and keeps no bundle.

Locally:

```sh
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=/path/to/siege-stack-upload.jks
export GODOT_ANDROID_KEYSTORE_RELEASE_USER=<key alias>
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=<keystore password>
GODOT=~/godot/godot tools/build_release.sh      # tests, then build/siege-stack.aab
```

`PLAY_BUILD=check tools/build_release.sh` runs the same signed export with a throwaway key to check that it works, then deletes the bundle and the key. Never upload a bundle signed with any key other than the real upload key: the first upload fixes the key for good.

The version name is `config/version` in `project.godot`. The version code is derived from it (1.9.1 becomes 10901), so every Play upload needs a higher `config/version` than the last one.

## The upload key

Not created yet. One key does both jobs: it signs the APK on GitHub and is the Play **upload key** for the bundle.

1. On your own PC (keytool asks for the password, so it is never written down):

   ```sh
   keytool -genkeypair -v -keystore siege-stack-upload.jks -storetype PKCS12 -alias siegestack -keyalg RSA -keysize 2048 -validity 10000
   base64 -w0 siege-stack-upload.jks > siege-stack-upload.b64
   ```

   Use the same password for the key as for the keystore (PKCS12 does this by default). Godot signs the bundle with one password.
2. Repo Settings > Secrets and variables > Actions: `RELEASE_KEYSTORE_BASE64` (the text in `siege-stack-upload.b64`), `RELEASE_KEYSTORE_PASSWORD`, `RELEASE_KEY_ALIAS` (`siegestack`).
3. Back up the `.jks` file and its password outside the repo. Losing the upload key means asking Google support to reset it.

The APK signed with this key will not install over the earlier debug APKs: uninstall those first.

## Steps in Play Console

These need you, in the browser. Do them in order.

1. **Create app.** Name "Siege Stack: Tower Cannon", default language English (United States), type Game, Free. Accept the declarations.
2. **App content.** Fill in each section with the answers in [app-content.md](app-content.md).
3. **Store listing.** Paste the text from [listing.md](listing.md). Upload the icon, feature graphic and phone screenshots from [graphics/](graphics). Category Strategy, your contact email.
4. **Play App Signing.** Accept the default (Google keeps the app signing key). The first bundle you upload sets the upload key.
5. **Closed test.** Testing > Closed testing > create a track, upload the `.aab`, add at least 12 testers, roll it out and share the opt-in link. At least 12 testers must stay opted in for 14 days in a row.
6. **Apply for production.** Steps 5 and 6 apply to personal developer accounts made after 13 November 2023; other accounts can go straight to step 7. After the 14 days, Dashboard > Apply for production access.
7. **Production release.** Production > Create new release, upload the latest `.aab`, "What's new" text from [listing.md](listing.md), countries, send for review.

## Checks before each upload

- Target SDK is 36 (`gradle_build/target_sdk` in the Android Play preset). Expect Play to ask for API 37 from around August 2027.
- `config/version` is higher than the last uploaded version.
- The bundle is signed with the upload key, not the debug key (`keytool -printcert -jarfile siege-stack.aab`).
- If anything adds network access, ads or analytics, update [app-content.md](app-content.md), the Data safety form and the privacy policy first.
