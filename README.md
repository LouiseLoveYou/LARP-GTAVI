*Compatibility layer source for running an Xbox Series title natively on Windows via D3D12 (GPL-3.0-or-later).*

# 🌙 LARP GTAVI

## 💜 Description

**LARP GTAVI** is a community-enhanced fork of **larp** (itself a modified version of **VIctory**), built as a compatibility layer to run an Xbox Series title natively on Windows using files supplied by the user.

It does not focus on a single GPU vendor: it supports **AMD**, **NVIDIA**, and **Windows / Linux / Proton** setups, along with audio fixes, custom display options, controller/keyboard/mouse support, and crash diagnostics.

This repository contains **no game files, code, or assets**. You must provide your own copy of the game. It is not affiliated with or endorsed by the game's developer or publisher.

## 🔮 What It Adds & Fixes

* **Multi-GPU & Shader Stability:** Fixes for AMD `amdxc64` shader compilation crashes (DXIL `size_view_handle` non-uniform buffer queries and automatic skip of `cad3ecfdcdcf2a7d` / `LARP_LEAVE_OUT`), cache cleanup workflows, NVIDIA shader heap setup via `larp nv-profile`, and laptop / integrated GPU routing.
* **Audio & DSP:** Restored phone call and voice audio (`xapu.dll`, `acphal.dll`, XMA2 overlap carry/resume) plus standalone CPU DSP reverb (`chad.dll`).
* **Display, Controls & Mods:** Custom output resolutions (`1440p`, `1080p`, `936p`, `720p`) without Frame 0 assert, windowed/borderless/fullscreen modes, `LARP_DARK_TITLE`, live exposure (`LARP_EXPOSURE`), HDR10 (`LARP_HDR`), Raw Input mouse & keyboard (`LARP_CONTROLS`), native DualSense / DualShock 4 HID support, button prompt selection (`LARP_PROMPTS`), and a built-in `mods\` loader.
* **Performance & Diagnostics:** VRAM presets (`series-s` and `series-x`), per-frame pipeline compilation wait cap (`LARP_PIPELINE_WAIT_MS=8`), DirectStorage/preload tuning, startup hardware advisor, and sanitized log packaging (`larp zip-logs`).
* **Localisation:** 9-language UI localisation (`--lang` / `LARP_LANGUAGE` / F10 menu) with OS detection and Unicode/CJK rendering.

## ☕ Instructions

### 🌸 Torrent & Executable Setup

1. Download your own copy of the game via your torrent client and let the download finish completely with all files verified (avoid launching while incomplete or missing files).
2. Extract or locate the unpacked game folder containing `game_scarlett_master.exe` and the `.rpf` files.
3. Extract the **LARP GTAVI** release package into its own `Larp\` folder (for a `FULL` release, `bin\larp.exe` and the supporting folders are already in place; for an `UPDATE` archive, copy `larp.exe` directly into your existing `Larp\bin\` folder).
4. Run `configure.cmd` once and select your unpacked game folder when prompted.

### 💜 Quick Start & Tweaks

* **GPU Routing & Launch:** On laptops or dual-GPU setups, set `Larp\bin\larp.exe` to **High Performance** in Windows **Settings > System > Display > Graphics**, then start with `series-s.cmd` (8–12 GB VRAM) or `series-x.cmd` (16 GB+ VRAM).
* **Shader Compilation:** Wait for the shader compilation counter at the top of the screen to hit **100%** — keyboard, mouse, and controller inputs stay held until compilation finishes.
* **NVIDIA Shader Heap:** Run once from an Administrator PowerShell window (no NVIDIA Profile Inspector needed):

```powershell
& "C:\path\to\Larp\bin\larp.exe" nv-profile --mb 2048
```

Use `--mb 1024` for 8 GB VRAM cards. To generate a sanitized log archive with your Windows username stripped:

```powershell
& "C:\path\to\Larp\bin\larp.exe" zip-logs
```

* **Controls & Saves:** Copy `docs\controls.example.ini` to `Larp\controls.ini` for custom keybindings, and copy `saves\` and `storage\` into `Larp\data\7952987A\` to migrate saves. Close Steam or DS4Windows if they intercept your controller.

## ✨ Fast Self-Diagnosis

| Symptom / Error | Cause & Fix |
| :--- | :--- |
| `exit -2005270523` (`0x887A0005` after loading) | GPU Device Removed. On NVIDIA, run `larp nv-profile --mb 2048` (or `1024` for 8 GB) in Admin PowerShell. On 8–12 GB GPUs, use `series-s.cmd` and set `stream_budget = 2500` in `options.ini`. |
| `exit -1073741819` (`0xC0000005` on AMD RX 9060 XT / 9070 / 9070 XT) | AMD `amdxc64` shader compiler crash. Update `Larp\bin\larp.exe` and delete the entire `Larp\cache` folder before launching so cached DXIL rebuilds cleanly. |
| `exit -1073740791` (`WaterTarget: no host copy`) | Wrong GPU or out of VRAM. Force `Larp\bin\larp.exe` to High Performance in Windows Graphics Settings, launch `series-s.cmd`, and set `stream_budget = 2000` in `options.ini`. |
| `exit -2147483645` (`+0x3e42541` after title screen) | Missing `\data\ttdb\graphics\ttdb_graphics.ttpf` (`34,411,776` bytes). Check that your game files include the `graphics\` subfolder. |
| `exit -2147483645` (`+0x247af2d` at System Init, Frame 0) | Custom output resolution assert. Use a build with the resolution fix or remove `resolution = ...` from `settings.ini`. |
| `no replacement shaders` | `larp.exe` was run outside the full `Larp\` layout. Keep it in `Larp\bin\` alongside `shader-replace\`, `dlss\`, and `fsr\`, and launch via `series-s.cmd` or `series-x.cmd`. |

## 📜 Project Structure

* 📁 `apps/larp` — Application entry point, F10 overlay menu, and input handling.
* 📁 `crates` — Core Rust crates, GPU/shader hooks, and platform compatibility layers.
* 📁 `shaders/replace` — Replacement shaders and AMD compute shader translations.
* 📁 `docs` — Guides for setup, crash codes, controls/mods, FAQ, and CLI / `LARP_*` environment variables.
* 📁 `locales` — UI translation catalogs across 9 languages.
* 📄 `Cargo.toml` & `Cargo.lock` — Rust workspace manifest and locked dependencies.

## 🕯️ Technical Considerations

* 💻 Built in Rust with supporting C/C++ build tooling (`dxc.exe` from the Windows 10/11 SDK and Visual Studio 2022 C++ Build Tools on Windows 10/11 x64).
* 🛡️ Preserves both the untouched original `larp` release (`1c2a608` on `stock-original` / `v1c2a608-stock-original`) and the community-enhanced fork (`main`).
* 📦 Provides sanitized log archives (`larp zip-logs`) under `Larp\logs\` to simplify bug reports without exposing local usernames.

## 💜 Links, Mirrors & Credits

* **Repository & Mirrors:** Maintained on GitHub (`iceboerg00/larp-amd`, forked from `gamingwithhomie/larp`) with a Codeberg mirror at `https://codeberg.org/gamingwithhomie/larp` and community/backup updates on Fluxer at `https://fluxer.gg/AIsq2bg7`.
* **Credits:** *VIctory* by Marvisak and contributors, *larp* by `gamingwithhomie` and `iceboerg00`, features ported from *Darner* (`GPL-3.0-or-later`), and community contributors across PRs and testing.

---

*Made with ☕, Rust and cozy lofi vibes.* 🌙
