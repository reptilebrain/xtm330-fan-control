# Contributing to xtm330-fan-control

Run `sh tests/curve.sh` before opening a PR against main. Describe any hardware tests and review the [cooling safety checks](docs/installation.md#safety-warning) before testing on a device.

## Publish an OpenWrt release

Update `version` in `packaging/build.sh`. Use a new package version for each release. For example, package
`1.2.3-r1` requires tag `v1.2.3-r1`. Review the version change in a PR and wait
for CI on the merged commit. From a clean checkout, replace the example
tag with the exact package version before running these commands.

```sh
git switch main
git pull --ff-only origin main
tag=v1.2.3-r1
git tag -a "$tag" -m "Release $tag" origin/main
git push origin "refs/tags/$tag"
```

Push one new tag at a time. CI tests the tagged commit, builds the unsigned
APK and checks the filename and SHA256 before publishing both files on
[GitHub Releases](https://github.com/reptilebrain/xtm330-fan-control/releases). No personal token is needed in CI.
Branch pushes and PRs cannot trigger the release job.

Check the release assets and run `sha256sum -c xtm330-fan-control-1.2.3-r1.apk.sha256`
with the actual version. Keep versioned download links and commands in
the README and guides paired with the same published build. Update those
examples in a follow-up PR when appropriate. The latest release link
follows GitHub automatically.

If a run fails, inspect the logs and check for a draft or published release
before retrying. Never move a published tag or replace its assets. For a
version mismatch, correct the package version or push a new matching tag.
