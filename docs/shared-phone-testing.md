# Shared phone testing

The `publish-shared-vercel.yml` workflow publishes every pushed branch to the
same Vercel production project. The Vercel domain follows the most recently
completed workflow deployment; local, unpushed work is not published. Keep
repository write access limited to trusted collaborators because pushed code
is publicly deployed and the workflow uses deployment credentials.

The website is at `https://dido-live.vercel.app/`. The latest Android build is linked from `https://dido-live.vercel.app/install/`.
The page offers an ARM 64-bit release APK, which is compatible with most
current Android phones.

The workflow file must first be merged into the repository's default branch.
Existing work branches need to include that commit before their pushes can
trigger the workflow.

## GitHub Actions secrets

Add these repository secrets under **Settings > Secrets and variables >
Actions**:

- `VERCEL_TOKEN`: a Vercel token allowed to deploy this project.
- `VERCEL_ORG_ID`: the Vercel team/account ID for the project.
- `VERCEL_PROJECT_ID`: the Vercel project ID that owns `dido-live.vercel.app`.
- `ANDROID_KEYSTORE_BASE64`: Base64-encoded stable Android test keystore.
- `ANDROID_KEYSTORE_PASSWORD`: the keystore password.
- `ANDROID_KEY_ALIAS`: the key alias.
- `ANDROID_KEY_PASSWORD`: the key password.

Generate a dedicated test key once with `keytool`; keep the `.jks` file and
passwords safe, and do not commit them:

```powershell
keytool -genkeypair -v -keystore dido-live-testing.jks -keyalg RSA -keysize 2048 -validity 10000 -alias dido-live-testing
[Convert]::ToBase64String([IO.File]::ReadAllBytes("dido-live-testing.jks"))
```

Save the command's Base64 output directly as the
`ANDROID_KEYSTORE_BASE64` GitHub secret. Do not paste it into chat or source
files. After the first installation, subsequent builds signed with this same
key can update the app without uninstalling it. If a phone already has a
locally signed build, Android may require uninstalling that build once before
installing the CI-signed APK.

## Vercel project setting

The Vercel project must have `dido-live.vercel.app` assigned as its production
domain. Disable automatic Git production deployments for that project so a
native Vercel build cannot race with this workflow and replace the shared URL
without the APK downloads. In Vercel's Git project settings, an Ignored Build
Step such as `exit 0` skips Git-triggered builds; the workflow deploys a
prebuilt static output through the CLI to the production alias.

The public domain is updated for every pushed branch. If several branches are
pushed close together, runs are serialized and the newest pending run replaces
older pending runs.
