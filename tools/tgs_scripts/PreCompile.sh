#!/bin/bash

./InstallDeps.sh

set -e
set -x

#load dep exports
#need to switch to game dir for Dockerfile weirdness
original_dir=$PWD
cd "$1"
. dependencies.sh
cd "$original_dir"

# Nuke ALL build caches so tgui and the DM compile start from scratch.
# Stale webpack/yarn caches have shipped outdated bundles (missing new
# interfaces, e.g. MtfDispatch) and stale client-side stored chat has been
# kicking players; a clean slate avoids both classes of problem.
echo "Clearing old build caches..."
cd "$1"

# tgui caches (webpack + yarn PnP)
rm -rf tgui/public/.tmp
rm -rf tgui/.yarn/cache
rm -rf tgui/.yarn/unplugged
rm -rf tgui/.yarn/build-state.yml
rm -rf tgui/packages/tgui/.webpack-cache

# Compiled bundle output — force a full re-emit of every bundle
rm -f tgui/public/tgui.bundle.js \
	tgui/public/tgui.bundle.css \
	tgui/public/tgui-panel.bundle.js \
	tgui/public/tgui-panel.bundle.css \
	tgui/public/tgui-say.bundle.js \
	tgui/public/tgui-say.bundle.css

# DM build artifacts
rm -f baystation12.dmb baystation12.rsc baystation12.dyn.rsc

# Client-side BYOND chat/asset caches on the game host (safe to delete;
# they are rebuilt on next connect)
rm -rf data/tgui_panel
rm -rf data/asset_cache

echo "Caches cleared."
cd "$original_dir"

# update rust-g
if [ ! -d "rust-g" ]; then
	echo "Cloning rust-g..."
	git clone https://github.com/tgstation/rust-g
	cd rust-g
	~/.cargo/bin/rustup target add i686-unknown-linux-gnu
else
	echo "Fetching rust-g..."
	cd rust-g
	git fetch --tags
	~/.cargo/bin/rustup target add i686-unknown-linux-gnu
fi

echo "Deploying rust-g..."
git checkout "$RUST_G_VERSION"
env PKG_CONFIG_ALLOW_CROSS=1 ~/.cargo/bin/cargo build --ignore-rust-version --release --target=i686-unknown-linux-gnu --features hash
mv target/i686-unknown-linux-gnu/release/librust_g.so "$1/librust_g.so"
cd ..

# compile tgui (from a cold cache — full recompile of every bundle)
echo "Compiling tgui..."
cd "$1"
env TG_BOOTSTRAP_CACHE="$original_dir" TG_BOOTSTRAP_NODE_LINUX=1 CBT_BUILD_MODE="TGS" tools/bootstrap/node tools/build/build.js
