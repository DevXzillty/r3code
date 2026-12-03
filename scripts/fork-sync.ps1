# Brings R3 Code's latest work (which already includes T3 Code's nightlies) into the `mine` branch.
#
#   powershell -File scripts\fork-sync.ps1                 # merge R3's feat/bots-v1
#   powershell -File scripts\fork-sync.ps1 -T3Tag <tag>    # merge a T3 Code release tag R3 hasn't merged yet
#   powershell -File scripts\fork-sync.ps1 -NoPush         # merge locally only
#
# It merges and never rebases, so your commits keep their history and git's rerere replays conflict
# resolutions you've already made. See FORK.md.
param(
  [string]$T3Tag,
  [switch]$NoPush
)

$ErrorActionPreference = "Continue"
Set-Location (Split-Path -Parent $PSScriptRoot)

function Invoke-Git {
  & git @args
  if ($LASTEXITCODE -ne 0) { throw "git $($args -join ' ') failed (exit $LASTEXITCODE)" }
}

$branch = (git branch --show-current).Trim()
if ($branch -ne "mine") { throw "Switch to the 'mine' branch first (you're on '$branch')." }
if (Test-Path (Join-Path (git rev-parse --git-dir) "MERGE_HEAD")) {
  throw "A merge is still in progress. Finish it (git commit) or cancel it (git merge --abort) first."
}
if (git status --porcelain --untracked-files=no) {
  throw "You have uncommitted changes. Commit or stash them first."
}

Write-Host "Fetching R3 Code and T3 Code"
Invoke-Git fetch r3
Invoke-Git fetch upstream

if ($T3Tag) {
  Invoke-Git fetch --no-tags upstream "refs/tags/${T3Tag}:refs/tags/${T3Tag}"
  $source = "refs/tags/$T3Tag"
} else {
  $source = "r3/feat/bots-v1"
}

git merge-base --is-ancestor $source HEAD
if ($LASTEXITCODE -eq 0) {
  Write-Host "Already up to date with $source."
} else {
  $incoming = (git rev-list --count "HEAD..$source").Trim()
  Write-Host "Merging $incoming new commits from $source"
  git merge --no-edit $source
  if ($LASTEXITCODE -ne 0) {
    $conflicts = @(git diff --name-only --diff-filter=U)
    if ($conflicts.Count -gt 0) {
      Write-Host ""
      Write-Host "These files conflict with your changes:"
      $conflicts | ForEach-Object { Write-Host "  $_" }
      Write-Host ""
      Write-Host "Fix each one, then: git add <files>; git commit --no-edit; git push origin mine"
      Write-Host "Or cancel the update with: git merge --abort"
      exit 1
    }
    # rerere resolved every conflict from earlier fixes; review them in the merge commit.
    Write-Host "Earlier conflict fixes were reused for every conflict."
    Invoke-Git commit --no-edit
  }
  git diff --quiet ORIG_HEAD HEAD -- pnpm-lock.yaml
  if ($LASTEXITCODE -ne 0) { Write-Host "Dependencies changed: run pnpm install." }
}

if ($NoPush) { exit 0 }
Invoke-Git push origin mine
if (-not $T3Tag) {
  # Keep the fork's feat/bots-v1 identical to R3's, so PRs to R3 start from the right place.
  git push origin "r3/feat/bots-v1:refs/heads/feat/bots-v1"
  if ($LASTEXITCODE -ne 0) { Write-Host "Couldn't update origin/feat/bots-v1; 'mine' is pushed anyway." }
}
Write-Host "Done."
