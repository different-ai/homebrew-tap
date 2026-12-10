# Differently for Homebrew

Install the [Differently](https://different-ai.github.io/differently/) CLI and server on macOS or Linux, on ARM64 or x86-64.

```sh
brew install different-ai/tap/differently
differently --version
differently-server version
```

The formula currently packages the [v0.1.0-rc.10 release candidate](https://github.com/different-ai/differently/releases/tag/v0.1.0-rc.10). See the [quickstart](https://different-ai.github.io/differently/docs/guides/quickstart/) to run your first sandbox.

To upgrade when the tap publishes a newer version, run `brew update` followed by `brew upgrade different-ai/tap/differently`.

## Updating the formula

For a new [upstream release](https://github.com/different-ai/differently/releases), update the version and all four platform checksums in `Formula/differently.rb` using that release’s `checksums.txt`. Update the release link above and run `brew test different-ai/tap/differently` against the newly installed version.
