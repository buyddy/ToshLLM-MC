# ToshLLM MC 0.88.8

ToshLLM MC adds NVIDIA CUDA device discovery and engine selection to ToshLLM on Intel Macs. Use a supported NVIDIA GPU for local LLM inference, image and video generation, or Whisper audio processing. AMD Metal remains available on compatible hardware.

**Download `ToshLLM-MC-0.88.8-x86_64.dmg` from this release.** This build targets Intel (`x86_64`) Macs running macOS 14 or later.

New in 0.88.8: a [dynamic engine loader](#dynamic-engine-loader) is the bundled engine. It starts llama.cpp, PolyStrata-mc or QEmac for each model, and QEngine models appear in the library through a [pointer GGUF](#run-qengine-models-create-a-pointer-gguf). In-app updates are off, because upstream ToshLLM releases don't include these changes.

![ToshLLM MC dashboard showing an AMD Radeon RX Vega 64 on Metal and an NVIDIA GeForce RTX 3090 on CUDA](Assets/toshllm-mc-dashboard.png)

## What’s included

| Workload | Engine | Availability |
| --- | --- | --- |
| Local LLM inference | The dynamic engine loader, which starts llama-mc (the CUDA and Metal build of llama.cpp), PolyStrata-mc or QEmac | The loader is included. **Install the engines separately**; llama-mc is the one every setup needs. |
| Image and video generation | stable-diffusion.cpp (`sd-cli`) with CUDA and Metal support | Included in the app |
| Audio transcription and dictation | Whisper.cpp (`whisper-cli` and `whisper-server`) with CUDA and Metal support | Included in the app |

Get the LLM engine from the [llama-mc v1.1.1 release](https://github.com/buyddy/llama-mc/releases/tag/llama-mc-v1.1.1). For CUDA on any of the three engines, install the NVIDIA driver and start its firmware service using the [intel-mac-cuda installation guide](https://github.com/buyddy/intel-mac-cuda).

## Install ToshLLM MC

1. Open the DMG and drag **ToshLLM.app** to **Applications**. It shows as **ToshLLM MC**, and keeps the settings and model library of an earlier ToshLLM install.
2. Open ToshLLM MC. The app is ad hoc signed and unnotarized. If macOS blocks it and you trust the download, follow [Apple’s instructions for opening an app from an unidentified developer](https://support.apple.com/en-us/102445).
3. With the firmware service running, check the dashboard for your NVIDIA GPU. Use the GPU rescan button if you started the service after opening ToshLLM.

## Dynamic engine loader

The bundled engine, `ToshLLM.app/Contents/Resources/bin/llama-server`, is a loader rather than llama.cpp itself. Each time the server starts, it checks the model and starts an installed engine to run it:

| Model | Engine | Launcher it starts |
| --- | --- | --- |
| A QEngine model: a [pointer GGUF](#run-qengine-models-create-a-pointer-gguf) or the QEngine folder | QEmac | `qemac-llama-server-mc` |
| A GGUF whose architecture has a PolyStrata-mc profile, such as Qwen4-35B-A3B (`qwen4exp`) | PolyStrata-mc | `strata-llama-server-mc` |
| Every other model | llama.cpp | `llama-server-mc` |

To use it, keep **Engine** in ToshLLM **Settings** on **Bundled (official)**, and install the engines you want with each one's `install.sh`. llama-mc, from its [v1.1.1 release](https://github.com/buyddy/llama-mc/releases/tag/llama-mc-v1.1.1), is needed for every setup; PolyStrata-mc and QEmac are optional.

- **Finding engines:** it looks in `$HOME/.local/bin`, `/usr/local/bin` and each engine's install folder. Without PolyStrata-mc, its models go to llama.cpp. Without QEmac, a QEngine model fails to start, and the log says QEmac is missing.
- **Settings:** it passes ToshLLM's command line to the engine unchanged, including your **Extra arguments**. For QEmac it swaps a pointer for the folder it names and adds the pointer's vision projector; the context (`-c`) goes through as you set it.
- **Engine name:** the server card's **Configured engine** shows the engine that is running: **QEngine** (QEmac 0.1.2 or later), **PolyStrata** or **llama.cpp**. This also works with **External…**.
- **Context window:** the server card shows the context window the engine actually loaded, not just the context setting. The setting offers 128K, 256K and 512K; if **Extra arguments** overrides it (for example `-c 220160`), or an engine's profile sets its own limit, the card shows that real size, such as **215K context**. This also works with **External…**. While the server is starting or stopped, it shows the setting.
- **Logs:** its messages appear in the server log in llama.cpp's format, so ToshLLM's diagnosis reads them. A copy goes to `~/Library/Logs/ToshLLM-mc/engine-launcher.log`.
- **Fallback:** if PolyStrata-mc or QEmac can't run a model, the log says why. Models that llama.cpp can also load are handed to it; QEngine models aren't, because llama.cpp can't load them.

To see the choice without starting anything:

~~~sh
TOSH_ENGINE_DRY_RUN=1 /Applications/ToshLLM.app/Contents/Resources/bin/llama-server -m /path/to/model.gguf
~~~

To use one engine for every model, set **Engine** to **External…** and enter its launcher's full path, such as `/usr/local/bin/llama-server-mc`.

The loader is a script in the app bundle; [helpers/engine-launcher/package.sh](helpers/engine-launcher/package.sh) installs it into a built app.

## Qwen4 performance across engines

These ToshLLM MC runs used **Qwen4-35B-A3B** and the same prompt, “write me a quick sort in Python.” The test system ran macOS 15.8.3 with a **24 GB GeForce RTX 3090**, a **Radeon RX Vega 64**, and **64 GB of system RAM**. In every run, the engine loaded the vision components onto the Vega 64 using Metal.

| Engine | Largest tested context with all routed experts in VRAM | Generation at that context | Generation at 256K |
| --- | ---: | ---: | ---: |
| QEngine (QEmac) | **215K** | **444.6 tok/s** | **439.4 tok/s** |
| PolyStrata-mc | **170K** | **215.7 tok/s** | **168.3 tok/s** |
| llama.cpp (llama-mc) | **171K** | **94.8 tok/s** | **76.6 tok/s** |

Generation speed is the dashboard’s **Last generation** reading for that request. Context sizes are as displayed by ToshLLM. These results describe the model build and engine settings used for each run. Keeping all routed expert weights in VRAM still leaves system RAM in use for other parts of inference.

### Fastest run shown

QEngine reached **444.6 tok/s** at **215K context**. ToshLLM reported **24.9 GB of 32 GB total VRAM** in use.

![ToshLLM MC dashboard showing QEngine generating at 444.6 tokens per second at 215K context](Assets/toshllm-mc-qwen4-qengine-444-6-toks.png)

### Generation at 256K context

**QEngine (QEmac) · 439.4 tok/s**

![ToshLLM MC server card showing QEngine generating at 439.4 tokens per second with a 256K context](Assets/toshllm-mc-qwen4-qengine-256k.png)

**PolyStrata-mc · 168.3 tok/s**

![ToshLLM MC server card showing PolyStrata generating at 168.3 tokens per second with a 256K context](Assets/toshllm-mc-qwen4-polystrata-256k.png)

**llama.cpp (llama-mc) · 76.6 tok/s**

![ToshLLM MC server card showing llama.cpp generating at 76.6 tokens per second with a 256K context](Assets/toshllm-mc-qwen4-llama-cpp-256k.png)

## Run QEngine models: create a pointer GGUF

ToshLLM's library lists `.gguf` files, and a QEngine model is a folder of safetensors files. A pointer is a small GGUF header, under 1 KB with no weights, that stands for the folder. With one in place, the library offers the model under the folder's name with **QEngine** as its maker, and the dynamic engine loader runs the folder in QEmac.

QEmac installs the tool as `qemac-make-pointer`. Give it the model folder:

~~~sh
qemac-make-pointer /path/to/Qwen4-35B-A3B-INT4-DenseINT8-QEngine
~~~

It writes `Qwen4-35B-A3B-INT4-DenseINT8-QEngine.gguf` inside the folder, so the pointer moves with the folder.

- **Vision:** a `*mmproj*.gguf` in the folder is used automatically. For a projector stored elsewhere, add `--mmproj /path/to/model.mmproj.gguf`. The tool links it beside the pointer as `<pointer name>.mmproj.gguf`, which gives the model the **Vision** badge and its settings button in the library.
- **Other options:** `--out FILE` writes the pointer somewhere else (one folder only); several folders can be given at once; `--force` replaces an existing pointer. A file that isn't a pointer is never overwritten.

Then pick the pointer in the library and start the server with **Engine** set to **Bundled (official)**. ToshLLM's thinking and vision controls work as usual. Settings that only apply to llama.cpp, such as the KV cache type, are ignored: QEmac takes its settings from its own profile.

## Mix NVIDIA CUDA and AMD Metal in llama.cpp

Mixed cards are a llama.cpp feature. Use the dynamic engine loader with a model that runs on llama.cpp, or set **External…** to `llama-server-mc`. In the server configuration:

1. Under **Engine and hardware**, set **GPU** to **Default**. The picker will display **Default GPU**.
2. Under **Services and advanced options**, put your device list in **Extra arguments**. For one NVIDIA card and one AMD card, enter:

   ~~~text
   --device CUDA0,MTL0 --split-mode layer
   ~~~

3. Start or restart the server. Use the device names reported by your installed `llama-server-mc --list-devices` if they differ from the example.

**Keep the server’s GPU picker on Default for mixed cards.** Selecting an individual card there can override the device list or cause a startup error.

![ToshLLM MC server configuration with Default GPU selected and the Extra arguments field below](Assets/toshllm-mc-mixed-gpu-settings.png)

## Use CUDA for images, video, and audio

- **Images and video:** In the Images or Video workspace, select a model and choose the NVIDIA device in the GPU picker. ToshLLM uses the included CUDA-capable `sd-cli`.
- **Audio:** In Audio Studio, choose a Whisper model and select your NVIDIA GPU before transcribing. For dictation with Whisper, select the CUDA device in the Whisper settings. ToshLLM uses the included Whisper executables.
- **Metal:** Choose a compatible AMD device in the relevant GPU picker to run that workload with Metal.

### Image generation on CUDA

In this run, the bundled stable-diffusion.cpp engine (`sd-cli`) used an NVIDIA GeForce RTX 3090 to generate a 1,024 × 1,024 image with Z-Image Turbo in 16 seconds at eight steps.

![ToshLLM MC Image Studio showing a generated arctic fox, the GeForce RTX GPU selection, and the 16-second generation time](Assets/toshllm-mc-sd-cuda.png)

## Credits and license

ToshLLM MC is based on [ToshLLM by Engelbert Delgado and contributors](https://github.com/engeldlgado/toshllm). CUDA support uses the [intel-mac-cuda project](https://github.com/buyddy/intel-mac-cuda). See the repository’s [license](LICENSE).
