# Bloodshot setup

What `nimshot render`, `verify` and `still` need. `nimshot preview` needs none of it.

## Contents

- [Linux (and the cloud)](#linux-and-the-cloud)
- [macOS](#macos)
- [Gotchas](#gotchas)

## Linux (and the cloud)

Tested on Ubuntu 24.04, x86-64, 4 cores, no GPU (Mesa's CPU Vulkan), 31 December 2026, Bloodshot at
`6429ad0` with Blood 0.0.23.

```sh
sudo apt-get install -y clang-19 glslc libavcodec-dev libavformat-dev libavutil-dev libswscale-dev \
  libharfbuzz-dev libfribidi-dev libexif-dev libglu1-mesa-dev libicu-dev mesa-vulkan-drivers \
  libcairo2-dev libfontconfig-dev libpng-dev zlib1g-dev libwayland-dev libxkbcommon-dev
mkdir -p ~/.local/opt/wgpu-29 && cd ~/.local/opt/wgpu-29 && \
  curl -sSLO https://github.com/gfx-rs/wgpu-native/releases/download/v29.0.1.1/wgpu-linux-x86_64-release.zip && \
  unzip -oq wgpu-linux-x86_64-release.zip
git clone https://github.com/anomalyco/bloodshot && cd bloodshot && ./scripts/install-toolchain.sh
printf '#!/bin/sh\nexec clang-19 -Wno-incompatible-function-pointer-types "$@"\n' > ~/cc19.sh && chmod +x ~/cc19.sh
export BLOODSHOT=$PWD BLOOD_CC=~/cc19.sh
```

Then `nimshot render examples/operetta.ts`. 2D films render at about 4 frames a second at 1080p60 (a 9 s
film takes about 2.5 minutes). 3D path tracing falls back to the CPU, about a minute a frame: that is a
job for a Mac.

## macOS

Bloodshot's own setup (`docs/setup.md` in its repo) covers the Mac. nimshot's part is the same: build
the film library, which the CLI puts in `/usr/local/lib`. Not tried yet.

## Gotchas

- `cc19.sh` exists because FFmpeg 6.1's headers trip clang-19's
  `incompatible-function-pointer-types` error.
- Without `libwayland-dev` and `libxkbcommon-dev`, Blood silently caches a stub UI package that fails at run
  time, even for headless renders. Bloodshot's script now says so.
- Bloodshot links only from system library directories: a `-L` outside the package is rejected
  (`a path stays inside its package`), hence `/usr/local/lib` (set `NIMSHOT_LIBDIR` to change it).
- Blood relinks the player only when `nimfilm.blood` changes; the CLI copies it on every build.
- Bloodshot changes fast. On 31 December 2026 `draw_panel_spec` and `draw_text_spec` had become
  `draw_panel` and `draw_text`, and the proof of concept's `package.blood` patch no longer applied.
