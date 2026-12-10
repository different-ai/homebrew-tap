# Differently for Homebrew

Install the [Differently](https://different-ai.github.io/differently/) CLI and server on macOS or Linux, on ARM64 or x86-64.

```sh
brew install different-ai/tap/differently
differently --version
differently-server version
```

The formula packages Differently [v0.1.0-rc.10](https://github.com/different-ai/differently/releases/tag/v0.1.0-rc.10). See the [quickstart](https://different-ai.github.io/differently/docs/guides/quickstart/) to run your first sandbox.

To upgrade when the tap publishes a newer version, run `brew update` followed by `brew upgrade different-ai/tap/differently`.

## How the formula follows a release

Nobody edits the formula by hand after a release.

The [`update`](.github/workflows/update.yml) workflow runs every hour, and on demand from the Actions tab. It reads the [releases](https://github.com/different-ai/differently/releases) of Differently and takes the highest version, release candidates included. `install.sh` chooses the same way, so both ways to install give the same release. GitHub lists the releases of one day by name, which puts `rc.9` before `rc.10`, so the workflow does not take the first one listed.

When the formula names an older release, the workflow runs `scripts/update-formula.sh`. The script writes the tag, the four checksums from the release's `checksums.txt` and the release link above. The workflow then opens a pull request from the branch `update/differently`. A newer release replaces the commit on that branch, so one pull request is open at a time.

The [`check`](.github/workflows/check.yml) workflow runs on every pull request. It does this:

- It compares the tag, the four checksums and the release link with the release the formula names.
- It installs the formula on macOS and Linux with `brew install different-ai/tap/differently`.
- It runs `brew test`, `brew style` and `brew audit --strict`.
- It checks that `differently --version` and `differently-server version` print the formula's version.

## Who approves an update

`main` takes pull requests only. Each needs one approving review, from someone who neither opened it nor pushed to it last.

The `check` workflow gives that review to a pull request that is a release update and nothing else. The rule is `scripts/is-release-update.sh`:

- Only the formula and this README changed.
- The formula names a higher version than before.
- Both files are, byte for byte, what `scripts/update-formula.sh` writes for that release.

The workflow reads the rule from the base branch, so a pull request cannot change the rule that approves it. Every other pull request waits for a person.

GitHub lets nobody approve their own pull request. So who opens the update decides who approves it:

| The update is opened by | It is approved by | It is merged by |
| --- | --- | --- |
| the workflow's own token, with no setup | a person | that person |
| the updater app | the `check` workflow | the `update` workflow, as the app |

With no setup, GitHub also holds the workflows of the pull request until a person presses "Approve workflows to run" on it. The `update` workflow starts the check on the branch by itself, so its result is there without that.

### Set up the updater app

An organization owner does this once. No app is set up yet, so the second row has not run.

1. Create a GitHub App in the `different-ai` organization. It needs no webhook. Give it two repository permissions: read and write on Contents, and read and write on Pull requests.
2. Install the app on `different-ai/homebrew-tap` only.
3. In this repository, set the Actions variable `UPDATER_CLIENT_ID` to the app's client ID. Set the Actions secret `UPDATER_PRIVATE_KEY` to a private key generated for the app.

The `update` workflow merges the app's pull request at its next run after the approval, so within the hour. Turn on auto-merge in the repository's settings to have GitHub merge it as soon as it is approved.

## When the tap falls behind

Look for an open pull request from `update/differently` first. One whose check failed stays open until someone runs the check again. One that a person closed is not opened again for the same release: reopen it, or delete the branch.

Then look at the Actions tab. GitHub turns a schedule off in a public repository after 60 days without activity there. Enable the `update` workflow again and run it.

To write the update on your own machine, run the script and open a pull request with the result. It needs `curl` and `jq`.

```sh
scripts/update-formula.sh           # the newest release
scripts/update-formula.sh v0.1.0    # a named release
scripts/test.sh                     # the scripts' own tests
```
