#!/usr/bin/env bash
# Install the verification tools that are not in the IIC-OSIC-TOOLS 2026.09 image.
# The image has no root access, so all tools go into $TOOLS_PREFIX:
#   bin/   executables and links
#   opt/   tools with many files
#
#   scripts/setup_tools.sh            Install all tools
#   scripts/setup_tools.sh svlint ... Install only the given tools
#
# Each version is in the table below. Change a version only here,
# then run scripts/check_tools.sh to write test/verif/tools.lock.
# The Python tools are in test/verif/requirements.in (scripts/setup_venv.sh).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TOOLS_PREFIX="${TOOLS_PREFIX:-/foss/designs/.local}"
BIN="$TOOLS_PREFIX/bin"
OPT="$TOOLS_PREFIX/opt"
DL="$TOOLS_PREFIX/downloads"

SVLINT_VERSION=v0.9.5
EBMC_VERSION=6.2
ALLURE_VERSION=2.46.2
PICO_SDK_TOOLS_VERSION=2.3.1
PICO_SDK_TOOLS_TAG=v2.3.1-0
NODE_VERSION=v26.14.0
COVERVIEW_COMMIT=e02e77f9d8db5b69df3b02c9e154217bb03ff339
# sigrok publishes only nightly builds. check_tools.sh records the SHA-256 of the file.
SIGROK_URL=https://github.com/sigrokproject/sigrok-cli/releases/download/continuous/sigrok-cli-NIGHTLY-x86_64-debug.appimage

mkdir -p "$BIN" "$OPT" "$DL"
export PATH="$BIN:$PATH"

fetch() {  # fetch <url> <file>
    [[ -s "$DL/$2" ]] || curl -fL --retry 3 -o "$DL/$2" "$1"
}

install_svlint() {
    fetch "https://github.com/dalance/svlint/releases/download/$SVLINT_VERSION/svlint-$SVLINT_VERSION-x86_64-lnx.zip" svlint.zip
    rm -rf "$OPT/svlint" && mkdir -p "$OPT/svlint"
    python3 -m zipfile -e "$DL/svlint.zip" "$OPT/svlint"
    find "$OPT/svlint" -type f -name svlint -exec chmod +x {} \; -exec ln -sfn {} "$BIN/svlint" \;
}

install_ebmc() {
    fetch "https://github.com/diffblue/hw-cbmc/releases/download/ebmc-$EBMC_VERSION/ebmc_${EBMC_VERSION}_amd64.deb" ebmc.deb
    rm -rf "$OPT/ebmc" && dpkg-deb -x "$DL/ebmc.deb" "$OPT/ebmc"
    ln -sfn "$OPT/ebmc/usr/bin/ebmc" "$BIN/ebmc"
}

install_allure() {
    fetch "https://github.com/allure-framework/allure2/releases/download/$ALLURE_VERSION/allure-$ALLURE_VERSION.tgz" allure.tgz
    rm -rf "$OPT/allure-$ALLURE_VERSION" && tar -xzf "$DL/allure.tgz" -C "$OPT"
    ln -sfn "$OPT/allure-$ALLURE_VERSION/bin/allure" "$BIN/allure"
}

install_pioasm() {
    fetch "https://github.com/raspberrypi/pico-sdk-tools/releases/download/$PICO_SDK_TOOLS_TAG/pico-sdk-tools-$PICO_SDK_TOOLS_VERSION-x86_64-lin.tar.gz" pico-sdk-tools.tgz
    rm -rf "$OPT/pico-sdk-tools" && mkdir -p "$OPT/pico-sdk-tools"
    tar -xzf "$DL/pico-sdk-tools.tgz" -C "$OPT/pico-sdk-tools"
    ln -sfn "$(find "$OPT/pico-sdk-tools" -type f -name pioasm | head -1)" "$BIN/pioasm"
}

install_sigrok() {
    # The container has no FUSE, so extract the AppImage and run its AppRun.
    fetch "$SIGROK_URL" sigrok-cli.appimage
    chmod +x "$DL/sigrok-cli.appimage"
    rm -rf "$OPT/sigrok-cli" && mkdir -p "$OPT/sigrok-cli"
    (cd "$OPT/sigrok-cli" && "$DL/sigrok-cli.appimage" --appimage-extract >/dev/null)
    cat > "$BIN/sigrok-cli" <<EOF
#!/usr/bin/env bash
export APPDIR="$OPT/sigrok-cli/squashfs-root"
exec "\$APPDIR/AppRun" "\$@"
EOF
    chmod +x "$BIN/sigrok-cli"
}

install_node() {
    fetch "https://nodejs.org/dist/$NODE_VERSION/node-$NODE_VERSION-linux-x64.tar.xz" node.tar.xz
    rm -rf "$OPT/node-$NODE_VERSION-linux-x64" && tar -xJf "$DL/node.tar.xz" -C "$OPT"
    for b in node npm npx; do ln -sfn "$OPT/node-$NODE_VERSION-linux-x64/bin/$b" "$BIN/$b"; done
}

install_coverview() {
    [[ -x "$BIN/npm" ]] || install_node
    if [[ ! -d "$OPT/coverview/.git" ]]; then
        git clone -q https://github.com/antmicro/coverview "$OPT/coverview"
    fi
    git -C "$OPT/coverview" fetch -q origin
    git -C "$OPT/coverview" checkout -q "$COVERVIEW_COMMIT"
    (cd "$OPT/coverview" && npm ci --no-audit --no-fund && npm run build)
}

# OxCaml (for pio_check of MarcosAsh) is not installed. We decided on Dec 9
# that we do not need it now. The build also stops with "out of memory" in a
# WSL with 7.6 GB. The install steps are in the git history (commit 8300cee).

ALL=(svlint ebmc allure pioasm sigrok node coverview)
for t in "${@:-${ALL[@]}}"; do
    echo "=== $t"
    "install_$t"
done

echo "Done. Add $BIN to PATH (it is in /foss/designs/.bashrc), then run scripts/check_tools.sh."
