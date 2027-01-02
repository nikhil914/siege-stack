# App content answers

Answers for the App content page in Play Console, checked against the code of 1.9.2. The order in the console may differ. Check them again before shipping ads, analytics, accounts, purchases or anything online.

## Privacy policy

Before publishing the first version with in-app updates, change the page. It says the game sends no device data and works fully offline. Add that the game asks Google Play for updates, and that Google handles the app version and device details for that.

https://nikhil914.github.io/siege-stack/privacy/

The page is served from the separate public repo `nikhil914/nikhil914.github.io`, so it stays up if this repo is made private. The game links to it from Settings > Privacy policy.

## Ads

**No**, the app does not contain ads. There is no ad SDK. The only outside library is Google's Play In-App Updates.

## Sign-in details (app access)

**All functionality is available without special access.** There is no login. Later levels, powers and tanks open by playing.

## Content rating (IARC questionnaire)

- Email for the certificate: redbrickdev914@gmail.com
- Category: Game

| Question | Answer | Basis |
| --- | --- | --- |
| Violence | Yes, mild cartoon violence | Cannons and tanks fire at towers of blocks until the crown on top falls. Cartoon crews stand beside the towers. They duck, panic and say things like "Ow!", but shots never hurt or remove them. No blood, injury or death. |
| Fear or horror | No | |
| Sexual content or nudity | No | |
| Bad language | No | Every text is in `kit/strings.gd`. |
| Alcohol, tobacco or drugs | No | |
| Gambling, real or simulated | No | Gold comes from battles, daily tasks and chapter chests in fixed amounts (`rules/siege_daily.gd`). Nothing is won by chance. |
| Buying digital goods | No | Gold can't be bought. There is no billing library. |
| Users interact or share content | No | Single player, no chat or sharing. |
| Shares location | No | No location permission. |

The questionnaire works out the rating. A low one such as PEGI 7 or ESRB Everyone is likely, but that is a guess.

## Target audience and content

Suggested age groups: **13-15, 16-17 and 18 and over**.

This one is your call, because the art could be read either way.

- Could look aimed at children: cartoon crews with big heads and big eyes, bright colours, short jokey speech bubbles. Pip, the small round apprentice gunner, is on most screenshots and on the feature graphic, and could pass for a child.
- Points to teens and adults: the crews are gunners, masons and fireworks makers in a siege, and nothing says any of them is a child. Battles turn on wind, angle, weight and balance, difficulty climbs over 100 levels, and the store text never speaks to children.

Google can reject a 13+ app when its listing looks made for children, and names "youthful animation" and "young characters in graphic assets" as examples ([source](https://support.google.com/googleplay/android-developer/answer/9867159)). If that happens, first swap the feature graphic for one without the crews.

If the form asks whether the listing could unintentionally appeal to children, "Yes" is the cautious answer because of Pip and the cartoon style. "No" can be argued from the second point.

Adding any group under 13 brings in the Families policy. The game has no ads, tracking or data collection, but the extra review isn't worth taking on for a first release.

## Data safety

- Does your app collect or share any of the required user data types? **No**
- The listing then says no data is collected and no data is shared.

Basis:

- The released bundle asks for one permission, `VIBRATE`. There is no internet permission.
- Progress, settings and a short play log (times to the first shot and win, last level, losses) are written only to `user://save.json` in the app's own storage (`kit/save.gd`). Android backup is off (`allowBackup` is false).
- The daily siege reads the phone's date on the device and sends nothing.
- Share hands the daily result, as text, to the app the player picks on the phone's share sheet. The game itself sends nothing.
- The play log opens with seven taps on the version in Settings. It leaves the phone only if the player presses Share there.
- From the first version after 1.9.2, the game asks the Play Store app on the phone whether an update is out. The Play Store does the network traffic, so the game still needs no internet permission. Google says the library uses device metadata, the app version and the list of installed modules, encrypted, not passed to third parties and deleted after a fixed period ([source](https://developer.android.com/guide/playcore/in-app-updates#data-safety)). None of these is a data type on the form as we read it, so the answer stays No. Google leaves that decision to the developer.
- Settings > Privacy policy opens the page in the phone's browser. The game passes no data along.

The form must be filled in even though nothing is collected.

## Advertising ID

**No.** The app does not use it: no ad or analytics SDK, and no `AD_ID` permission in the bundle.

## Government apps

**No.** An independent game.

## Financial features

**None of the listed features.** Gold is a score inside the game with no cash value.

## Health

**No health features.**

## News

**No**, this is not a news app.
