# Contributing

## Workflow (GitHub Flow)

1. `main` is protected: nobody pushes to it directly, everything goes through a pull request.
2. Create a short-lived branch from an up-to-date `main`:
   ```bash
   git switch main && git pull
   git switch -c feat/engine-hexboard
   ```
3. Branch names: `<type>/<short-description>` — e.g. `feat/hexa-sort-cascade`, `fix/hexa-merge-nw-slide`, `docs/extensibility`, `test/engine-fake-cell`.
4. Commit small and often. Push and open a PR as soon as there is something reviewable (draft PRs are fine).
5. At least **one other team member** reviews and approves. All conversations must be resolved and CI must be green.
6. Merge strategy: **TODO (team decision — see docs/adr)**.
7. The branch is deleted automatically after merge.

## Commit messages (Conventional Commits, in English)

```
<type>(<scope>): <description in imperative, lowercase>
```

Types: `feat`, `fix`, `refactor`, `test`, `docs`, `ci`, `chore`, `perf`, `style`, `build`, `revert`.

Examples (from the project statement):

```
feat(engine): add generic HexBoard with axial coordinates
feat(hexa-sort): implement cascade transfer rule
fix(hexa-merge): correct slide direction on north-west axis
test(engine): add unit tests for GameEngine with fake cell type
docs(readme): add extensibility guide
refactor(hexa-lines): extract line detection to Strategy
```

Commits are validated in CI by `commitlint` (`commitlint.config.mjs`).

## Git identity (important for contribution tracking)

Your commits only count as yours on GitHub if the commit e-mail is linked to your GitHub account:

```bash
git config --global user.name  "Your Name"
git config --global user.email "the-email-of-your-github-account@example.com"
```

## Troubleshooting: Android build behind an HTTPS-inspecting antivirus (Windows)

**Symptom.** `flutter build apk` or `flutter run` fails while Gradle downloads something, with:

```
javax.net.ssl.SSLHandshakeException: PKIX path building failed ... unable to find valid certification path to requested target
```

**Cause.** Some antivirus products (Norton, and others with "encrypted traffic scanning") re-sign every HTTPS connection with their own root certificate. Windows trusts that root, so `flutter pub get` works, but the JDK bundled with Android Studio uses its own truststore and rejects it.

`systemProp.javax.net.ssl.trustStoreType=Windows-ROOT` does **not** fix it: the JetBrains Runtime shipped with Android Studio has no `Windows-ROOT` keystore.

**Fix (per user, no admin rights, nothing committed to the repo).** Copy the JDK truststore, add the antivirus root to the copy, and point Gradle at the copy. In PowerShell (Norton's root shown; other products store theirs elsewhere — export it from `certmgr.msc` > Trusted Root Certification Authorities if needed):

```powershell
$kt  = "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe"
$dst = "$env:USERPROFILE\.gradle\hexablock-truststore.p12"
New-Item -ItemType Directory -Force "$env:USERPROFILE\.gradle" | Out-Null
Copy-Item "C:\Program Files\Android\Android Studio\jbr\lib\security\cacerts" $dst
& $kt '-J-Duser.language=en' -importcert -noprompt -alias norton-web-mail-shield-root `
  -file "C:\ProgramData\Norton\Antivirus\wscert.pem" -keystore $dst -storetype PKCS12 -storepass changeit
& $kt '-J-Duser.language=en' -list -keystore $dst -storetype PKCS12 -storepass changeit -alias norton-web-mail-shield-root
```

The last command must print the alias as a `trustedCertEntry`. Then create `%USERPROFILE%\.gradle\gradle.properties` (use your own user name in the path):

```properties
systemProp.javax.net.ssl.trustStore=C:/Users/<you>/.gradle/hexablock-truststore.p12
systemProp.javax.net.ssl.trustStoreType=PKCS12
systemProp.javax.net.ssl.trustStorePassword=changeit
```

Notes:

- Quote `'-J-Duser.language=en'` in PowerShell; unquoted, PowerShell splits it at the dot. The English locale avoids a `keytool` formatting crash with the Spanish locale.
- The copy does not receive CA updates from future Android Studio versions. If an unrelated download starts failing with the same error, repeat the steps.
- If Gradle then fails with `os error 10053` while auto-installing SDK packages, the antivirus is blocking that download. Install the missing packages from Android Studio > SDK Manager instead: the SDK Platform and the exact NDK version named in `flutter_tools` (`compileSdkVersion` and `ndkVersion` in `FlutterExtension.kt`, also shown in the Gradle error).

## Using AI

AI assistance is allowed **only** if documented in `AI_USAGE.md`. Never commit AI-generated code you cannot explain.
