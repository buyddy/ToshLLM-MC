# ToshLLM MC 0.88.3

ToshLLM MC adds NVIDIA CUDA device discovery and engine selection to ToshLLM on Intel Macs. Use a supported NVIDIA GPU for local LLM inference, image and video generation, or Whisper audio processing. AMD Metal remains available on compatible hardware.

**Download `ToshLLM-MC-0.88.3-x86_64.dmg` from this release.** This build targets Intel (`x86_64`) Macs running macOS 14 or later.

![ToshLLM MC dashboard showing an AMD Radeon RX Vega 64 on Metal and an NVIDIA GeForce RTX 3090 on CUDA](Assets/toshllm-mc-dashboard.png)

## What’s included

| Workload | Engine | Availability |
| --- | --- | --- |
| Local LLM inference | llama-mc, the CUDA and Metal build of llama.cpp | Install separately. **The DMG does not include the llama.cpp package.** |
| Image and video generation | stable-diffusion.cpp (`sd-cli`) with CUDA and Metal support | Included in the app |
| Audio transcription and dictation | Whisper.cpp (`whisper-cli` and `whisper-server`) with CUDA and Metal support | Included in the app |

Get the LLM engine from the [llama-mc v1.1.1 release](https://github.com/buyddy/llama-mc/releases/tag/llama-mc-v1.1.1). For CUDA on any of the three engines, install the NVIDIA driver and start its firmware service using the [intel-mac-cuda installation guide](https://github.com/buyddy/intel-mac-cuda).

## Install ToshLLM MC

1. Open the DMG and drag **ToshLLM.app** to **Applications**.
2. Open ToshLLM MC. The app is ad hoc signed and unnotarized. If macOS blocks it and you trust the download, follow [Apple’s instructions for opening an app from an unidentified developer](https://support.apple.com/en-us/102445).
3. With the firmware service running, check the dashboard for your NVIDIA GPU. Use the GPU rescan button if you started the service after opening ToshLLM.

## Set up the external LLM engine

1. Download the Intel macOS ZIP from the [llama-mc v1.1.1 release](https://github.com/buyddy/llama-mc/releases/tag/llama-mc-v1.1.1) and extract it.
2. In Terminal, change to the extracted directory and run the system-wide installer.

   ~~~sh
   sudo sh install.sh
   ~~~

   The installer places the engine and its libraries in `/usr/local/llama-mc` and creates the launcher link `/usr/local/bin/llama-server-mc`. For a per-user install, run `sh install.sh` and use the link at `$HOME/.local/bin/llama-server-mc`. [llama-mc installation guide](https://github.com/buyddy/llama-mc/blob/llama-mc-v1.1.1/docs/llama-mc-release.md)

3. In ToshLLM **Settings**, change **Engine** to **External…**. Enter `/usr/local/bin/llama-server-mc` in **External llama-server path**. For a per-user installation, enter the full path, such as `/Users/alex/.local/bin/llama-server-mc`.
4. In your server configuration, select a model and the NVIDIA CUDA device, then start the server. Restart any running server to apply an engine change.

### Use the Bundled Engine setting with a symlink

After installing llama-mc, you can link its launcher into the app as `llama-server`. For a system-wide llama-mc installation and ToshLLM in **Applications**, run:

~~~sh
app_bin="/Applications/ToshLLM.app/Contents/Resources/bin"
launcher="/usr/local/bin/llama-server-mc"

test -d "$app_bin" &&
  test -x "$launcher" &&
  ln -s "$launcher" "$app_bin/llama-server"
~~~

For a per-user installation, set `launcher="$HOME/.local/bin/llama-server-mc"` before running the command. For a custom installation, use the full path to its `llama-server-mc`. If `llama-server` already exists in the app, inspect it before creating the link. The command leaves an existing file in place.

In ToshLLM **Settings**, choose **Bundled (official)** and restart your server. The bundled engine path now resolves to your installed launcher.

Adding an external symlink inside the app changes its signed contents and can fail strict macOS signature verification. Use the **External…** setup above if you want to preserve the downloaded app’s signature.

## Mix NVIDIA CUDA and AMD Metal for LLM inference

Use the installed `llama-server-mc` launcher through **External…** or the bundled symlink described above. In the server configuration:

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
