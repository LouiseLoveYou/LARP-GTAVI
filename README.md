*This project is a modified edition based on the original work of **Marvisak** (`VIctory`) and **gamingwithhomie** (`larp`), adapted and maintained by **Louise** (`LouiseLoveYou`).*

# 🌙 LARP GTAVI (`_modified`)

## 💜 Description

**LARP GTAVI (`_modified`)** is a native **Windows** compatibility layer designed to run **Xbox Series** binaries and runtime environments via **Direct3D 12**, maintained by **Louise** (`LouiseLoveYou`) on top of the foundational architecture created by **Marvisak** (`VIctory`) and **gamingwithhomie** (`larp`).

While the original repositories established the crucial proof of concept for translating system calls and bootstrapping a D3D12 context, running them in practice was constrained to narrow hardware setups: build failures on modern toolchains (`MSYS2 / CLANG64`), critical instability on **AMD Radeon RX 6000 / RX 7000** architectures, memory overflows on **8 GB VRAM** GPUs, audio crackling, XInput-only controller support, and a CLI-only workflow.

This modified edition (`_modified`) stabilizes, cleans up, and extends the runtime while maintaining strict traceability against upstream files:

| Domain | Base Version (`VIctory` / `larp`) | Modified Edition (`_modified`) | Direct Benefit |
| ----- | ----- | ----- | ----- |
| **GPU Support** | Tuned almost exclusively for NVIDIA; crashes on RDNA 2 / RDNA 3 | Dedicated **AMD RX 6000 & RX 7000** fixes (D3D12 barriers, shaders, VRAM) | Stable execution without artifacts or `DEVICE_HUNG` |
| **Build System** | Hardcoded flags, linker errors under recent compilers | Reproducible builds under **MSYS2 / CLANG64**, MSVC, and C++/Rust | Deterministic compilation without manual patching |
| **VRAM Management** | Aggressive static allocations saturating 8 GB cards | Dynamic budget regulation ($V_{\text{allocated}} \le 0.85 \cdot V_{\text{budget}}$) | Eliminates stutters caused by PCIe system RAM swapping |
| **Audio Pipeline** | Thread coupled to the render loop, crackling and dropouts | Decoupled **WASAPI** engine running at real-time priority (`MMCSS`) | Smooth, low-latency audio without desynchronization |
| **Controllers** | **XInput** protocol only (Xbox controllers) | Native **DualSense (PS5)** & **DualShock 4 (PS4)** + XInput | Plug-and-play USB/Bluetooth with zero third-party tools |
| **Interface** | Command-line interface (CLI) with scattered flags | **GUI Launcher** with hardware profiles and pre-flight checks | Visual configuration and one-click launch |
| **Architecture** | Mixed files, hardcoded settings, incomplete licensing | Strict **`_modified`** suffix, externalized configs, and **GNU GPL-3.0** | Full upstream traceability and open-source compliance |

*Note: Every modified or newly introduced source module carries an explicit `_modified` suffix to preserve full clarity against upstream code.*

## 🔮 Key Features & Improvements

**🌸 AMD Graphics Fixes (`RDNA 2` / `RDNA 3`)**
* Explicit synchronization of resource state transitions (`D3D12_RESOURCE_STATES`) prior to every render pass.
* Strict $256\text{-byte}$ alignment for *Constant Buffers* and sanitized DXIL / SPIR-V *Root Signatures*.
* Dynamic capping of local video memory (`L1`) to prevent overflows on **8 GB** GPUs (such as the Radeon RX 7600).

**🔊 Low-Latency Audio Subsystem**
* Complete isolation of the audio mixing thread from on-the-fly shader compilation spikes.
* Circular buffer dynamically calibrated to the hardware sample rate ($48\text{ kHz}$).
* Automatic device recovery when plugging or unplugging Windows audio outputs at runtime.

**🎮 Native Input & Controllers**
* Low-level **HID / SDL GameController** polling for **Sony DualSense (PS5)** and **DualShock 4 (PS4)** over both USB and Bluetooth.
* Seamless coexistence with standard **XInput** controllers without player index conflicts.
* Radial analog stick calibration with configurable deadzones in `runtime_modified.ini`.

**✨ GUI Launcher & Diagnostics**
* Instant switching between three tuned runtime profiles (`--low-latency`, `--rdna-balanced`, `--vram-saver`).
* Automated pre-flight system checks verifying D3D12 feature levels, GPU drivers, configuration integrity, and connected controllers.
* Timestamped execution logs for streamlined debugging.

## ☕ Instructions

### 🌸 Compilation

Clone the repository and build the project using **MSYS2 / CLANG64**:

```bash
git clone [https://github.com/LouiseLoveYou/LARP-GTAVI-modified.git](https://github.com/LouiseLoveYou/LARP-GTAVI-modified.git)
cd LARP-GTAVI-modified
./scripts/build_clang64_modified.sh
