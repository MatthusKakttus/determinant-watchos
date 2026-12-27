# Contributing to Aether X from this fork

Determinant is a fork of [Aether X](https://github.com/calini/aether-x-watchos). Features and fixes can go back to it; the branding stays here.

**The one rule: a pull request branch starts from `upstream/main`, never from this repo's `main`.** The feature is then merged into this repo.

| Kind of change | Where it lives | Goes to Aether X? |
|---|---|---|
| Features and fixes | A branch started from `upstream/main` | Yes, by pull request |
| Name, bundle ID, website, push gateway | `Config/Branding.xcconfig` | No |
| Icon, accent colour, README | This repo's `main` | No |
| Signing team, anything specific to one Mac | `Config/Local.xcconfig` (git-ignored) | No |
| APNs key (`.p8`) | The push gateway's server | No, and never in any repo |

Folders, target and module are still called `AetherXWatch`, so commits apply in both repos. Don't rename them.

## Setup, once

A second working folder keeps Aether X's code apart from this repo's `main`. It gets its own copy of the built SDK, which is instant and takes no extra disk space on APFS.

```bash
git remote add upstream https://github.com/calini/aether-x-watchos.git   # skip if it exists
git fetch upstream
git worktree add --detach ../aether-x-upstream upstream/main
ln -s "$PWD/Config/Local.xcconfig" ../aether-x-upstream/Config/Local.xcconfig
for f in MatrixSDKFFI.xcframework Sources SDKBuild.xcconfig; do
  cp -Rc "Packages/MatrixRustSDK/$f" ../aether-x-upstream/Packages/MatrixRustSDK/
done
```

After rebuilding the SDK here, delete those three copies and run the loop again.

## Send a feature

1. In `../aether-x-upstream`:
   ```bash
   git fetch upstream && git switch --no-track -c my-feature upstream/main
   xcodegen
   ```
2. Build, test and commit.
3. Check that nothing personal is in it. This should print nothing:
   ```bash
   git diff upstream/main...HEAD | grep -iE 'determinant|matthusk|DEVELOPMENT_TEAM|\.p8'
   ```
4. Push, then open the pull request. `-R` matters: without it, `gh` targets this fork.
   ```bash
   git push -u origin my-feature
   gh pr create -R calini/aether-x-watchos --head MatthusKakttus:my-feature
   ```
5. Merge `my-feature` into this repo's `main` without waiting for the review. This is also how to try it on a watch, because Aether X's own bundle ID may not sign with another team.

## Get Aether X's updates

```bash
git fetch upstream && git merge upstream/main
```

Merge rather than rebase, because `main` is public.

## Push notifications, later

- The code that registers for push can go to Aether X.
- The gateway URL and app ID go in `Config/Branding.xcconfig`.
- The push entitlement needs a paid Apple account, so it goes in an entitlements file that only this fork has.
