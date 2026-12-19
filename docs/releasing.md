# Release and recovery

The working candidate is **3.0.0+40**. Build 40 follows the last repository build, 39. Confirm the highest version code across **all** Play tracks, including drafts and testing, before tagging. If 40 is taken, increase the code, update the changelog and repeat validation. This branch has no public release target until a maintainer creates a matching protected version tag.

## Prepare the repository

1. Require review for changes to the default branch and release workflows. Protect creation of `v*` tags and prevent updating or deleting them. Restrict deployment environments to trusted tags, require reviewers and disable self-approval. Environment names alone do not enforce approvals.
2. Set the Pages source to GitHub Actions. Verify the current custom domain, HTTPS configuration and `/15puzzle/` base path before rollout. Changing scheme, hostname or port creates a different browser storage origin.
3. Configure the following protected environments. Never commit credentials. Confirm the upload certificate in Play Console before setting its fingerprint.

| Environment | Configuration and access |
| --- | --- |
| `android-signing` | Secrets `KEYSTORE_B64` and `KEYSTORE_PROPS_B64` each contain a gzip-compressed file encoded as base64. Use the existing upload JKS and UTF-8 properties. Set variable `ANDROID_UPLOAD_CERT_SHA256` to the upload certificate fingerprint in hex, with or without colons. |
| `google-play-internal` | Secret `SERVICE_ACCOUNT` contains the service account JSON for the existing Play app. Restrict it to the testing track. |
| `github-release` | Only this job needs permission to write repository contents. Approve when the signed AAB and web ZIP are ready for public download. |
| `github-pages` | Allow Pages deployment with an OIDC token. Approve independently after checking the web artifact and rollback copy. |

The original keystore mapping is intentional. `key_alias` selects the entry, `password_store` unlocks the private key and `password_key` unlocks the keystore. Do not swap them in CI. A missing or mismatched fingerprint stops signing. Keep release credentials out of local builds and PRs.

Leave the repository variable `PURCHASE_VERIFICATION_URL` unset until [the backend, store catalog and payment recovery](purchases.md) have passed testing. The URL becomes public in a configured release. The [privacy and store disclosures](privacy.md) must reflect the actual deployment.

## Rehearse the candidate

Follow [the build and test instructions](../README.md) from a clean checkout. [Check](../.github/workflows/check.yml) runs on PRs, selected branches, manual dispatch and release calls. Compare the resolved application lockfile to Git after each host build. Dependabot checks Pub, Gradle, Actions and browser test dependencies weekly. Review Flutter SDK upgrades separately, updating the pinned version, toolchain and lockfile together.

- **Android** — Build both debug flavors and the minified unsigned Play AAB. The package is `com.artemchep.fifteenpuzzle`, with `.os` and `.debug` suffixes as applicable. Confirm API 24 minimum and API 36 target. Inspect the merged manifests for Play Games and billing isolation. Use bundletool to validate the AAB and build test APKs. Check ZIP alignment with `zipalign -c -P 16 4` and native library load segments on 64-bit targets. Launch on API 24 and a current 16 KB device. Use an actual Play-distributed upgrade for the original signing identity.
- **Gameplay** — Rehearse [a legacy upgrade](compatibility.md), a failed save, process death, offline play, a timed win, a rapid 5×5 shuffle and resizing. Test with TalkBack and VoiceOver, larger text and reduced motion. Compare frame timings and memory on the same device against the previous release. Check sign-in, cancellation and each leaderboard with a registered tester. Confirm that losing connectivity still displays victory. Use a fresh game for score tests.
- **Web** — Verify the ZIP, the Pages artifact and the live origin in a retained browser profile. Test cold load, keyboard, version, external links, share and copy. Preserve the previous deployment before switching traffic.
- **Linux and Snap** — Run the integration test in a disposable profile. Package the exact release bundle on amd64 with Snapcraft 9 and the core24 GNOME extension. Test install, startup, keyboard, URL handling, sharing, confinement, persistence and refresh from the currently published revision on a Snap-enabled Ubuntu system. Check the current store channel before a separate Snap release.
- **Apple** — Use a macOS runner for Swift package resolution, host tests, a macOS release and an unsigned iOS build. Exercise the iPhone simulator, iPad share popover, sandboxed preferences, keyboard input and launch after upgrade. Apple store distribution is outside this release workflow.

Release builds must regenerate platform plugin registration. Passing `--no-pub` after a debug build can leave the integration test plugin in a release registrant. If this happens, rerun the release build with its default Pub step and check `git diff --exit-code -- pubspec.lock`. Use independent checkouts for simultaneous builds that rewrite generated host files.

## Distribute

After review, create a new protected `vX.Y.Z` tag on a commit reachable from the default branch with the same version in [pubspec.yaml](../pubspec.yaml). The [release workflow](../.github/workflows/release.yml) rejects mismatches and existing releases. It runs the full checks, stages the unsigned AAB and Pages artifact for seven days, then signs the checked AAB in an isolated job. The Play and GitHub jobs reuse that signed artifact. Pages and GitHub use the same web files.

Approve the **internal** Play upload first. After the internal rehearsal, authorize GitHub release assets and generated notes, then Pages. Production Play promotion is a separate Play Console action. Promote the exact tested build in stages, pausing to check crashes, saved games and purchases between stages. No workflow automatically promotes to production or publishes a Snap.

Signing and distribution skip workflow reruns. If a release is interrupted, inspect the destination, existing uploads and artifact hashes before deciding whether to finish a missing step using retained artifacts or cut a new version. Never move an existing tag.

## Recover

- Halt a faulty Play rollout and ship a corrected build with a higher version code. Preserve the current save reader. A v2 client only sees the retained pre-migration checkpoint.
- Redeploy the last known-good web bundle on the same origin. For Snap, return the channel to the tested previous revision. Check preference compatibility before either rollback.
- If payments fail, stop activating checkout for new builds and keep verification and acknowledgement reconciliation running for outstanding transactions. Never mark an unverified payment successful.
- Avoid collecting raw saves, tokens, receipts or signing credentials in issue reports. Record the build, affected platform and reproducible steps.
