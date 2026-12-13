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

Push one new tag at a time. CI has read-only access. It tests a disposable
signature and produces an unsigned candidate. A tag alone does not publish.
After the tag run succeeds, use a reviewed checkout at the tagged main tip
on the signing host with Bash, GitHub CLI, jq, OpenSSL and the build tools.
Keep the unencrypted RSA private key in a private directory outside the
checkout, owned by the signer with mode 0600. Keep an encrypted offline
backup. Never upload this key or provide it to CI.

```sh
./packaging/publish.sh "$tag" /absolute/path/to/signing.key
```

The publisher downloads the successful tag build, compares its metadata
(including file hashes and hooks) with a clean build, signs a copy and
requires verification with the committed public key. It publishes the APK,
its final checksum and the public PEM. Recheck all three downloads using the
[installation guide](docs/packaging.md#download-and-verify). Update pinned
examples for each new revision and communicate the fingerprint separately.

If a run fails, inspect the logs and check for a draft or published release
before retrying. Never move a published tag or replace its assets. For a
version mismatch, correct the package version or push a new matching tag.
