# Automatic upload to Play internal testing

Actions > **Release** builds the signed bundle, creates the GitHub release, then uploads the bundle to the internal testing track of `com.redbrickdev.siegestack`. It signs in with Workload Identity Federation, so there is no JSON key to store.

## When it uploads

| Run | Result |
| --- | --- |
| Release with a new tag | Creates the release and uploads its bundle. The Play box doesn't matter. |
| Release with a tag that is already released, Play box ticked | Skips the build and uploads the `.aab` attached to that release. Use it when the first upload failed. |
| Release with a tag that is already released, box not ticked | Stops, as before. |
| Upload key secrets missing (debug build) | Never uploads. |
| `GCP_WORKLOAD_IDENTITY_PROVIDER` or `PLAY_SERVICE_ACCOUNT` empty | Creates the release, skips Play and leaves a notice on the run. |

Merging to `main` doesn't release anything by itself. The tag must match `config/version` on the branch you run from.

## Every release needs a new version code

Play refuses a `versionCode` it has already seen, on any track, even if that release was never rolled out. Before each release:

1. Raise `config/version` in `project.godot`.
2. In `export_presets.cfg` set `version/code` in both presets and `version/name` in the Android preset. The code comes from the name: 1.9.3 is 10903. A unit test fails if they don't match.
3. Add `docs/release-notes/v<version>.md`, merge, and run Release with the new tag.

## Setup, once

### Google Cloud

These commands need an existing project, workload identity pool and service account. Fill in the first three values and run them in Cloud Shell.

```sh
PROJECT_ID=<PROJECT_ID>
POOL=<POOL>
SA=<SERVICE_ACCOUNT_EMAIL>
REPO=nikhil914/siege-stack
gcloud config set project "$PROJECT_ID"
gcloud services enable androidpublisher.googleapis.com iamcredentials.googleapis.com sts.googleapis.com
PROJECT_NUMBER=$(gcloud projects describe "$PROJECT_ID" --format='value(projectNumber)')
gcloud iam workload-identity-pools providers create-oidc siege-stack \
  --location=global --workload-identity-pool="$POOL" \
  --issuer-uri="https://token.actions.githubusercontent.com" \
  --attribute-mapping="google.subject=assertion.sub,attribute.repository=assertion.repository" \
  --attribute-condition="assertion.repository=='$REPO'"
gcloud iam service-accounts add-iam-policy-binding "$SA" \
  --role=roles/iam.workloadIdentityUser \
  --member="principalSet://iam.googleapis.com/projects/$PROJECT_NUMBER/locations/global/workloadIdentityPools/$POOL/attribute.repository/$REPO"
gcloud iam workload-identity-pools providers list --workload-identity-pool="$POOL" --location=global --format='value(name)'
```

The repository name is case-sensitive here. The last command prints the full name of every provider in the pool; use the one ending in `/providers/siege-stack`.

### GitHub

Settings > Secrets and variables > Actions > **Variables**:

| Variable | Value |
| --- | --- |
| `GCP_WORKLOAD_IDENTITY_PROVIDER` | the full provider name, `projects/<number>/locations/global/workloadIdentityPools/<pool>/providers/siege-stack` |
| `PLAY_SERVICE_ACCOUNT` | the service account email |
| `PLAY_RELEASE_STATUS` | `draft`, only while the app has never been rolled out on any track. Delete it after the first rollout. |

### Play Console

- Users and permissions > the service account > App permissions > add Siege Stack and allow **Release apps to testing tracks**.
- One bundle must already be uploaded by hand, signed with the same upload key as the `RELEASE_*` secrets.

## When it fails

| Error | Fix |
| --- | --- |
| Version code has already been used | Raise the version and release again. |
| Only releases with status draft may be created on draft app | Set `PLAY_RELEASE_STATUS` to `draft`, then run Release with the same tag and the Play box ticked. |
| The caller does not have permission | Check the app permission in Play Console. A new permission can take a while to apply. |
| Package not found | Upload the first bundle by hand. |
| Sign-in to Google Cloud is refused | Compare the provider name and the repository name in its condition. |

## Actions minutes

The upload runs at the end of the release job, so it adds no second build. Commits that touch only workflows or docs should have `[skip ci]` in the message.
