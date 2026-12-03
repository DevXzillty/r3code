# This fork

`DevXzillty/r3code` is R3 Code ([rohit3a/t3code](https://github.com/rohit3a/t3code), branch
`feat/bots-v1`) plus my own changes on the `mine` branch. R3 merges every T3 Code nightly into
`feat/bots-v1`, so following R3 brings in both R3's and T3 Code's updates.

```
pingdotgg/t3code main      T3 Code       remote: upstream (fetch only)
        ↓ R3 merges each T3 nightly
rohit3a/t3code feat/bots-v1   R3 Code    remote: r3 (fetch only)
        ↓ fork-sync.ps1 merges it
DevXzillty/r3code mine     R3 + mine     remote: origin
```

- `mine` is the default branch. All my work goes here or in branches made from it.
- `feat/bots-v1` on origin is an untouched copy of R3's. Use it as the base for PRs to R3.

## Updating

```powershell
powershell -File scripts\fork-sync.ps1
```

It fetches R3 and T3 Code, merges R3's `feat/bots-v1` into `mine`, and pushes. If a file
conflicts, it lists the files and stops; fix them, then `git add`, `git commit --no-edit` and
`git push origin mine`. Git remembers each fix (rerere), so the same conflict resolves itself next
time.

To pick up a T3 Code release before R3 has merged it, pass its tag:
`scripts\fork-sync.ps1 -T3Tag v0.1.14-nightly.<date>.<build>`. When R3 merges that tag later,
it merges cleanly.

Always merge; never rebase `mine` onto R3. R3's history is full of merges, and rebasing would
replay every conflict and rewrite commits already pushed.

## Adding features without breaking updates

Every line changed in a file R3 or T3 Code also edits can conflict on a later update. So:

- Put new code in new files and folders (for example `apps/server/src/mine/`,
  `apps/web/src/components/mine/`). R3 does the same with its `bots/` and `r3/` folders.
- Where an existing file has to change, keep it to a small hook that calls into my files.
- Don't edit database migrations, and don't hard-code port 3773, `com.t3tools.t3code` or
  `T3 Code.app`.
- Before committing, run `pnpm run bots:compat` (R3's isolation check, which compares against
  `upstream/main`) and `node scripts/check-changed.ts r3/feat/bots-v1`. On Windows, the Linux
  updater tests in `scripts/r3-update/linux.test.ts` fail (they need symlinks and Linux temp
  paths); every other check passed on R3's `fe97f0990a`.

A feature others would want belongs in a PR to R3 instead: branch from `origin/feat/bots-v1`,
push it to origin and open the PR against `rohit3a/t3code` `feat/bots-v1`. Once it merges, the
next sync brings it back and there's nothing left to maintain here. R3's rules are in
`.github/CONTRIBUTING.md`.

## Running and building

Needs the Node version in `package.json` `engines` (26.13.1 now) and pnpm 12. On this PC, fnm
keeps that Node beside the system Node 24: typing `r3code` in PowerShell opens this folder and
switches to the pinned version (installing it if R3 moved on). Without the profile, use
`fnm exec --using=26.13.1 pnpm.cmd <command>`.

```powershell
pnpm install
$env:T3CODE_APP_FLAVOR = "r3"; pnpm dev:desktop    # run from source with dev data, not ~/.t3
```

R3's release job builds the Windows installer with the command below; it hasn't been tried here
yet. Give the version a `.mine.N` suffix after the R3 version you merged.

```powershell
$env:CI = "1"; $env:T3CODE_APP_FLAVOR = "standard"
node scripts/build-desktop-artifact.ts --platform win --target nsis --arch x64 --flavor r3 `
  --build-version 0.1.14-nightly.<date>.<build>.r3.<n>.mine.1 --output-dir <new folder>
```

The installer replaces any R3 Code in `%LOCALAPPDATA%\Programs\r3code`, and installing an official
R3 release later replaces this build the same way.

## Setting up another clone

The remotes and git settings live in `.git/config`, so a new clone needs them again:

```sh
git clone https://github.com/DevXzillty/r3code.git && cd r3code
git remote add r3 https://github.com/rohit3a/t3code.git
git config remote.r3.fetch '+refs/heads/feat/bots-v1:refs/remotes/r3/feat/bots-v1'
git remote set-url --push r3 no-push
git remote add upstream https://github.com/pingdotgg/t3code.git
git config remote.upstream.fetch '+refs/heads/main:refs/remotes/upstream/main'
git config remote.upstream.tagOpt --no-tags
git remote set-url --push upstream no-push
git config rerere.enabled true
git config rerere.autoUpdate true
git config merge.conflictStyle zdiff3
git fetch --all
```
