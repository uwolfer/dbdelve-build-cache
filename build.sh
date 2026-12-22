#!/bin/bash
# Builds DBDelve's dependencies the way a cloud session does and packs them.
# Runs as root, with DBDelve checked out in /home/user/dbdelve.
# Usage: build.sh OUTPUT_DIRECTORY
set -euo pipefail

output=$1
export HOME=/root
export PATH="$HOME/.cargo/bin:$PATH"
export DEBIAN_FRONTEND=noninteractive
# The session environment's settings: a different value is a different build.
export CARGO_INCREMENTAL=1
export CARGO_PROFILE_DEV_DEBUG=line-tables-only
target=$HOME/dbdelve-target

apt-get update
apt-get install -y build-essential pkg-config cmake curl git zstd \
  libfontconfig-dev libxkbcommon-dev libxkbcommon-x11-dev libwayland-dev \
  libdbus-1-dev unixodbc-dev

mkdir -p "$HOME/.cargo"
cat > "$HOME/.cargo/config.toml" <<EOF
[build]
target-dir = "$target"
[profile.dev.package."*"]
debug = false
EOF

if ! [ -x "$HOME/.cargo/bin/rustup" ]; then
  curl -fsSL https://sh.rustup.rs | sh -s -- -y --no-modify-path --default-toolchain none
fi

cd /home/user/dbdelve
git config --global --add safe.directory "$PWD"
rustup toolchain install

cargo test --locked --bin dbdelve --no-run
# Built by the tests themselves, on first use.
cargo build --locked -p dbdelve-plugin-echo
cargo clippy --locked --all-targets

git rev-parse HEAD:vendor > "$target/VENDOR_TREE"
mkdir -p "$output"
# DBDelve's own crate changes with every commit, and DuckDB's object files are
# already in its library. The slash keeps the first pattern off dbdelve-target.
tar c -C "$HOME" \
  --exclude='*/dbdelve-*' --exclude='*/dbdelve_*' --exclude='*/libdbdelve*' \
  --exclude=incremental --exclude=duckdb-sources \
  --exclude='libduckdb-sys-*/out/*.o' \
  dbdelve-target | zstd -T0 -10 -q -f -o "$output/deps.tar.zst"
ls -l "$output"

# GitHub refuses a release asset of 2 GiB or more.
[ "$(stat -c %s "$output/deps.tar.zst")" -lt 2147483648 ]
