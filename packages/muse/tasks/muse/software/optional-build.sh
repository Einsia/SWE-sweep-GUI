#!/usr/bin/env bash
set -euo pipefail

# User-startable, network-backed build of the two separately observed configurations.
[[ "$EUID" == 0 ]] || { printf 'Run as root after install.sh\n' >&2; exit 2; }
[[ "${1:-}" == fluid || "${1:-}" == lv2 ]] || { printf 'Usage: optional-build.sh fluid|lv2\n' >&2; exit 2; }
kind=$1
base=/opt/swe-gui/rebuilt
source_dir="$base/muse-source"
pin=8d1030d2fe2c57eae4d6316e79d86d4a147778e6
vitalium_pin=d3b62da2e83c69b0866af5bb2e29ac78dc8014cf
ubuntu_sources=/opt/swe-gui/apt/muse-ubuntu.list
test -r "$ubuntu_sources"
apt_ubuntu() { apt-get -o "Dir::Etc::sourcelist=$ubuntu_sources" -o Dir::Etc::sourceparts=- "$@"; }

DEBIAN_FRONTEND=noninteractive apt_ubuntu install -y --no-install-recommends \
  build-essential cmake ninja-build pkg-config extra-cmake-modules ladspa-sdk git \
  qtbase5-dev qttools5-dev qttools5-dev-tools libqt5svg5-dev libasound2-dev \
  libjack-jackd2-dev libsndfile1-dev libsamplerate0-dev libglu1-mesa-dev \
  libfluidsynth-dev libfluidsynth3
install -d -m 0755 "$base"
if [[ ! -d "$source_dir/.git" ]]; then
  git clone https://github.com/muse-sequencer/muse.git "$source_dir"
fi
git -C "$source_dir" fetch origin "$pin"
git -C "$source_dir" checkout --detach "$pin"
test "$(git -C "$source_dir" rev-parse HEAD)" = "$pin"
git -C "$source_dir" submodule update --init --recursive

common=(
  -DCMAKE_BUILD_TYPE=Release -DENABLE_RTAUDIO=OFF -DENABLE_LASH=OFF
  -DENABLE_LRDF=OFF -DENABLE_OSC=OFF -DENABLE_DSSI=OFF
  -DENABLE_VST_NATIVE=OFF -DENABLE_RUBBERBAND=OFF
  -DENABLE_INSTPATCH=OFF -DENABLE_PYTHON=OFF -DENABLE_FLUID=ON
)
if [[ "$kind" == fluid ]]; then
  cmake -S "$source_dir/src" -B "$base/fluid-build" -G Ninja \
    -DCMAKE_INSTALL_PREFIX=/opt/swe-gui/apps/muse \
    -DENABLE_LV2=OFF -DENABLE_LV2_GTK2=OFF "${common[@]}"
  cmake --build "$base/fluid-build" --target fluid_synth --parallel "${BUILD_JOBS:-4}"
  test -s "$base/fluid-build/synti/fluidsynth/fluid_synth.so"
  sha256sum "$base/fluid-build/synti/fluidsynth/fluid_synth.so" > "$base/fluid-module.sha256"
else
  DEBIAN_FRONTEND=noninteractive apt_ubuntu install -y --no-install-recommends \
    liblilv-dev libserd-dev libsord-dev lv2-dev libgtk2.0-dev libgtkmm-2.4-dev \
    libfftw3-dev libfreetype6-dev libx11-dev libxext-dev meson
  pkg-config --exists 'lilv-0 >= 0.24' 'serd-0 >= 0.30' 'sord-0 >= 0.16' 'lv2 >= 1.18' gtk+-2.0 gtkmm-2.4
  cmake -S "$source_dir/src" -B "$base/lv2-build" -G Ninja \
    -DCMAKE_INSTALL_PREFIX="$base/lv2-host" \
    -DCMAKE_INSTALL_RPATH="$base/lv2-host/lib/muse-4.3/modules" \
    -DENABLE_LV2=ON -DENABLE_LV2_GTK2=ON "${common[@]}"
  cmake --build "$base/lv2-build" --parallel "${BUILD_JOBS:-4}"
  cmake --install "$base/lv2-build"
  test -x "$base/lv2-host/bin/muse4"
  sha256sum "$base/lv2-host/bin/muse4" > "$base/lv2-host.sha256"

  vitalium_source="$base/vitalium-source"
  if [[ ! -d "$vitalium_source/.git" ]]; then
    git clone --recursive https://github.com/DISTRHO/DISTRHO-Ports.git "$vitalium_source"
  fi
  git -C "$vitalium_source" fetch origin "$vitalium_pin"
  git -C "$vitalium_source" checkout --detach "$vitalium_pin"
  test "$(git -C "$vitalium_source" rev-parse HEAD)" = "$vitalium_pin"
  git -C "$vitalium_source" submodule update --init --recursive
  meson setup "$base/vitalium-build" "$vitalium_source" --buildtype release \
    -Dplugins=vitalium -Dbuild-juce60-only=true -Dbuild-vst2=false \
    -Dbuild-vst3=false -Dbuild-lv2=true --prefix "$base/vitalium"
  ninja -C "$base/vitalium-build" -j "${BUILD_JOBS:-4}"
  ninja -C "$base/vitalium-build" install
  test -s "$base/vitalium/lib/lv2/vitalium.lv2/vitalium-lv2.so"
  sha256sum "$base/vitalium/lib/lv2/vitalium.lv2/vitalium-lv2.so" > "$base/vitalium-lv2.sha256"
fi
