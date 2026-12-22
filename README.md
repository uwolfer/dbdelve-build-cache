# dbdelve-build-cache

Prebuilt dependencies of [DBDelve](https://github.com/ShayanAbbas1/dbdelve), so
a fresh cloud development session does not spend over half an hour compiling
them. Nothing here is for running the app.

Run the `build` workflow by hand from the Actions tab now and then, mainly after
a dependency update. It checks whether the dependencies on DBDelve's `main`
changed. If they did, it runs `build.sh` and publishes a release with two files.
The newest two releases are kept, older ones deleted. Sessions download from
`releases/latest/download/`:

- `deps.tar.zst`: cargo's target directory without DBDelve's own crate. Unpack
  it in `/root`; it lands in `/root/dbdelve-target`.
- `key`: what it was built from.

Cargo reuses it only where the paths and settings match the build: root's home
in `/root`, the checkout in `/home/user/dbdelve`, x86_64 Ubuntu 24.04, and the
environment variables and cargo config at the top of `build.sh`. Anything that
does not match is compiled again, never used wrongly.

`dbdelve-target/VENDOR_TREE` names the git tree of `vendor/` it was built from.
Cargo compares those files by date, and a fresh clone's are always newer. Only
when `git rev-parse HEAD:vendor` prints the same tree may they be dated back:

    git ls-files -z vendor | xargs -0 touch -d 2020-01-01
