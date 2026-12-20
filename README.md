<p><a href="https://buymeacoffee.com/liawyer">☕ Support this project</a></p>
<div align="center">

<img src="docs/images/banner.svg" alt="The Last of Us Remastered on Apple Silicon Macs" width="100%">

### Play your own copy of *The Last of Us Remastered* natively on Apple Silicon, with aiming glitches fixed, experimental keyboard and mouse support, and incremental updates.

<p>
<a href="LICENSE"><img alt="License: GPL-2.0" src="https://img.shields.io/badge/license-GPL--2.0-2e7d32?style=flat-square"></a>
<img alt="macOS on Apple Silicon" src="https://img.shields.io/badge/macOS-Apple%20Silicon-111111?style=flat-square&logo=apple&logoColor=white">
<img alt="Graphics: Metal" src="https://img.shields.io/badge/graphics-Metal-5c6bc0?style=flat-square">
<img alt="Community project" src="https://img.shields.io/badge/status-community%20project-ef6c00?style=flat-square">
</p>

[**Overview**](#overview) &nbsp;·&nbsp; [**What's new in this fork**](#whats-new-in-this-fork) &nbsp;·&nbsp; [**Install**](#before-you-start) &nbsp;·&nbsp; [**Update an existing build**](#updating-an-existing-build) &nbsp;·&nbsp; [**Playing**](#playing) &nbsp;·&nbsp; [**Troubleshooting**](#troubleshooting)

</div>

> [!IMPORTANT]
> This repository contains **no game files**. You must supply your own legally obtained PS4 game dump.
> It does not include the game, copyrighted assets, PlayStation firmware or decryption keys.
> This is a technical recompilation project, **not** an official port, and it is not affiliated with
> Sony Interactive Entertainment or Naughty Dog.

## Overview

This is a fork of [PS4Recomp](https://github.com/wie-project/PS4Recomp), an ahead-of-time recompiler that
turns a PS4 game's executable into a native macOS application that renders with Apple's Metal. Nothing is
emulated at run time. This fork focuses on **The Last of Us Remastered** and fixes problems that appeared in it.

| | |
|---|---|
| **Game** | The Last of Us Remastered (PS4), Title ID `CUSA00552` |
| **Platform** | Macs with Apple Silicon (M1, M2, M3, M4). Intel Macs are not supported |
| **Graphics** | Metal, with optional MetalFX upscaling |
| **License** | GPL-2.0 |

## What's new in this fork

<a id="what-this-fork-fixes"></a>

| Feature / problem | In this fork |
|---|---|
| Rainbow streaks and corrupted distant objects when aiming | **Fixed at the root cause** in the recompiler: a buffer descriptor that the game's own shader builds lost its stride, which corrupted the depth-of-field blur weights |
| Heavy blur on distant objects while aiming | Off by default, and adjustable with `PS4_GNM_DOF_STRENGTH` (see [Advanced](#advanced)) |
| **Keyboard and mouse support (experimental)** | Enabled by default, with a live on/off toggle in Cmd + , Settings. WASD movement, mouse camera control, right-click to aim and left-click to fire through virtual DualShock 4 input. See [Mouse controls](#experimental-keyboard-and-mouse-mode). Native PC-style aiming is not implemented. |
| Mouse capture | Click to capture, F8 to release, and automatic release when switching apps. Existing controller support is preserved. |
| **Incremental updates (experimental)** | Update compatible retained builds for mouse support without re-extracting the PKG or recompiling the entire game. The original build is preserved. See [Update instructions](#updating-an-existing-build). |
| Hard to experiment with shaders | A shader replacement hook, `PS4_GNM_MSL_PATCH_DIR` |

## Gameplay

<!--
  Add your media here, then delete this comment.

  Video on YouTube (replace VIDEO_ID):
  [![Gameplay video](https://img.youtube.com/vi/VIDEO_ID/maxresdefault.jpg)](https://www.youtube.com/watch?v=VIDEO_ID)

  Before / after screenshots (put the files in docs/images/):
  | Before | After |
  |---|---|
  | ![Before](docs/images/before.png) | ![After](docs/images/after.png) |
-->

*Gameplay video and before/after screenshots coming soon.*

## Tested configuration

| Item | Tested configuration |
|---|---|
| Game | The Last of Us Remastered (PS4) |
| Title ID | CUSA00552 |
| Game version | 1.00 |
| Mac | M4 MacBook Air |
| macOS | 26 (Tahoe) |
| Graphics API | Metal |

> [!NOTE]
> This is the configuration the author tested. Other Apple Silicon Macs, macOS versions, game versions and
> RAM sizes have not necessarily been tested.

## Before you start

You will need:

- A Mac with **Apple Silicon** and an internet connection.
- A legally obtained PS4 dump of the game and its `.pkg` file (see Steps 3 and 4).
- **Plenty of free disk space** for the PKG, the extracted game, the build files and the generated app.
  Check it with `df -h "$HOME/Downloads"`.
- About 30 to 60 minutes, and no programming knowledge. You will copy and paste commands into Terminal.

> [!TIP]
> Never used Terminal? Press `Cmd + Space`, type **Terminal** and press Enter. To run a command, copy it from
> this page, click in the Terminal window, paste with `Cmd + V` and press Enter. Wait for the cursor to come
> back before pasting the next one.

**Where things go** (you only create these folders if told to):

| Purpose | Location |
|---|---|
| Project source | `~/Downloads/TLOU-PS4Recomp` |
| PKG extraction tool | `~/Downloads/ps4-pkg-tools` |
| Input PKG | directly inside `~/Downloads` |
| Decrypted game | `~/Downloads/TLOU_Decrypted/CUSA00552` |
| Generated app | `~/Downloads/TLOU_Mac_Build` |

## Step 1 — Install prerequisites

**1.1 Apple's command line tools**

```bash
xcode-select --install
```
If macOS says they are already installed, continue.

**1.2 Homebrew** (a tool installer). Follow the official instructions at <https://brew.sh/>, then check:

```bash
brew --version
```
If Terminal says `command not found: brew`, run the "Next steps" commands the Homebrew installer printed, then
close and reopen Terminal.

**1.3 The tools this project needs**

```bash
brew install git go cmake ninja freetype ffmpeg
```
Check that each prints a version:

```bash
git --version
go version
cmake --version
ninja --version
```

## Step 2 — Download this project

```bash
cd ~/Downloads
git clone --recursive https://github.com/Liawyer/TLOU-Remastered-Mac.git TLOU-PS4Recomp
cd ~/Downloads/TLOU-PS4Recomp
git submodule update --init --recursive
```
Already cloned it? Don't clone again, just run:

```bash
cd ~/Downloads/TLOU-PS4Recomp
git submodule update --init --recursive
```
Check where you are with `pwd`. The path should end with `/Downloads/TLOU-PS4Recomp`.

## Step 3 — Build the PKG extraction tool

This guide uses [ps4-pkg-tools](https://github.com/xXJSONDeruloXx/ps4-pkg-tools).

Run:

```bash
cd ~/Downloads
git clone --recursive https://github.com/xXJSONDeruloXx/ps4-pkg-tools.git
cd ~/Downloads/ps4-pkg-tools
```

If you already downloaded the tool, skip the cloning command.

Build the command-line tool:

```bash
make cli
```

Wait for the build to finish successfully before continuing.

## Step 4 — Decrypt your game

### 4.1 Place your PKG file in Downloads

Place your legally obtained game `.pkg` file directly inside:

```text
~/Downloads
```

The filename must contain `CUSA00552` and end in `.pkg`.

If you have multiple matching PKG files, move the extra files out of Downloads temporarily.

### 4.2 Run the extraction command

Copy and execute this entire block:

```bash
cd ~/Downloads/ps4-pkg-tools
PKG_COUNT="$(find "$HOME/Downloads" -maxdepth 1 -type f -iname '*CUSA00552*.pkg' | wc -l | tr -d ' ')"
if [ "$PKG_COUNT" -eq 0 ]; then
    echo "ERROR: No CUSA00552 PKG was found directly inside ~/Downloads."
    echo "Place your game PKG there and make sure its filename contains CUSA00552."
elif [ "$PKG_COUNT" -gt 1 ]; then
    echo "ERROR: Found more than one matching PKG."
    echo "Move all but the correct game PKG out of ~/Downloads, then run this block again."
else
    PKG="$(find "$HOME/Downloads" -maxdepth 1 -type f -iname '*CUSA00552*.pkg' -print -quit)"
    echo "Using PKG: $PKG"
    ./build/ps4-pkg-tool "$PKG" "$HOME/Downloads/TLOU_Decrypted"
fi
```

Do not close Terminal while extraction is running.

### 4.3 Verify the decrypted game

The tool should automatically create:

```text
~/Downloads/TLOU_Decrypted/CUSA00552
```

You do not need to create the `CUSA00552` folder yourself.

Verify that the directory exists:

```bash
test -d "$HOME/Downloads/TLOU_Decrypted/CUSA00552" \
  && echo "Game directory found." \
  || echo "ERROR: Game directory was not found. Check the extraction output."
```

Do not continue if the directory is missing.


## Step 5 — Build PS4Recomp

> [!TIP]
> **Shortcut:** once Step 4 has worked, you can run `bash build_tlou.sh` from the project folder. It checks your
> Mac and then does Steps 5 to 7 for you. If you prefer to do it by hand, continue below.

```bash
cd ~/Downloads/TLOU-PS4Recomp
./scripts/build.sh
```
This can take a while. When it finishes, check the result:

```bash
test -x ./bin/ps4-recomp && echo "PS4Recomp executable found." || echo "ERROR: PS4Recomp executable was not created."
./bin/ps4-recomp version --json
```
The second command should print JSON that contains version information.

## Step 6 — Generate the macOS app

First check that your decrypted game folder exists:

```bash
test -d "$HOME/Downloads/TLOU_Decrypted/CUSA00552" && echo "Game directory found." || echo "ERROR: Decrypted game directory is missing. Complete Step 4 first."
```

Then build the app:

```bash
cd ~/Downloads/TLOU-PS4Recomp
./bin/ps4-recomp build "$HOME/Downloads/TLOU_Decrypted/CUSA00552" -o "$HOME/Downloads/TLOU_Mac_Build" --standalone
```
The app is created in `~/Downloads/TLOU_Mac_Build`. It is built from your own game files, so do not share it.

## Step 7 — Find and launch the app

```bash
find "$HOME/Downloads/TLOU_Mac_Build" -maxdepth 4 -type d -name '*.app' -print
```
Open the path it prints (usually `.../TLOU_Mac_Build/eboot.app`) by double-clicking it in Finder, or with
`open "/the/path/it/printed.app"`. If nothing is printed, read the build output for errors.

> [!WARNING]
> If macOS says the app can't be opened or can't be verified, **right-click the app, choose Open, then click
> Open**, or review the message in **System Settings → Privacy & Security**. Don't turn off Gatekeeper
> globally just to get around this.

## Updating an existing build

**Already have the game running on your Mac? Do not delete it or its build folder.**
You may not need your original PKG or decrypted game files to get the experimental mouse update.

The optional incremental updater reuses your retained recompiled game objects, compiles just seven
input and settings runtime files, links a new executable and signs a **separate copy** of your app. It leaves the
original app and its build directory alone.

| What you still have | What to do |
|---|---|
| The complete build folder, including `build.ninja`, `runtime/`, `code_*.o` files and `eboot.app` | Try the incremental updater below |
| Only `eboot.app` (no build files) | The incremental updater cannot work; use your own decrypted game files and rebuild |
| Decrypted game files but no retained build objects | Pull the latest code and build normally using Steps 5 and 6; choose a separate output directory if you want to keep the working app |

> [!NOTE]
> The updater currently supports the **mouse-to-controller runtime and settings update** on compatible builds.
> It is not a universal upgrade tool for every PS4Recomp version or future recompiler/graphics change.
> The underlying incremental relink was tested on an M4 MacBook Air. The helper has passed
> filesystem/patch/build-graph compatibility tests, and a tester has confirmed the mouse-settings
> update works on macOS. Other macOS versions and build layouts are not guaranteed.

### Quick update — one command for existing testers

If you already have the source checkout at `~/Downloads/TLOU-PS4Recomp`, quit the game, back up your
saves, and paste this single command in Terminal:

```bash
cd "$HOME/Downloads/TLOU-PS4Recomp" && git switch main && git pull --ff-only origin main && BUILD="$(osascript -e 'POSIX path of (choose folder with prompt "Choose your complete existing TLOU build folder (not eboot.app)")')" && bash update_tlou.sh "${BUILD%/}"
```

When the folder picker appears, select your **complete existing build folder**, whether it is the
original `TLOU_Mac_Build`, the previous `TLOU_Mac_Build_Updated` mouse build, or a renamed build.
Do not select `eboot.app` itself. The updater checks compatibility and creates a separate sibling
folder named `TLOU_Mac_Build_v2` without overwriting your original. `v2` identifies this fork's
updated build, not the PS4 game version. Once it finishes, open
the new `eboot.app` through Finder. If the output folder already exists, choose a different name
using the manual steps below. If your source checkout has a different location, substitute that
path in the first part of the command. No full game recompilation is required for compatible builds.

### 1. Get the latest project files

Open Terminal and run the following. If you named your project folder differently,
substitute its actual path.

```bash
cd ~/Downloads/TLOU-PS4Recomp
git pull --ff-only
```

Alternatively, download a fresh copy of this project's source and run the updater from that folder.
Do not copy the updater script by itself; it needs the included `scripts/updates/` patches.

### 2. Check your old build (optional, read-only)

For the default build location created in Step 6 (`~/Downloads/TLOU_Mac_Build`):

```bash
bash update_tlou.sh --check "$HOME/Downloads/TLOU_Mac_Build"
```

If you renamed or moved your build folder, replace the quoted path above with the actual folder containing `build.ninja`, not the app itself.

A successful check means the expected runtime patch and retained object files are present.
It does not guarantee that the final link or signing will succeed.

### 3. Update and keep your previous app

For the default build location:

```bash
bash update_tlou.sh "$HOME/Downloads/TLOU_Mac_Build"
```

If you renamed or moved your old build, replace the quoted path with its actual location. Keep the quotes, especially if the folder name contains spaces.

By default, the updater creates a sibling folder named `TLOU_Mac_Build_v2`, such as
`~/Downloads/TLOU_Mac_Build_v2`, regardless of the old build name. You can also choose an explicit output folder:

```bash
bash update_tlou.sh "$HOME/Downloads/TLOU_Mac_Build" "$HOME/Downloads/TLOU_Mac_Build_v2_Test"
```

The script stops on incompatibility or a missing object file. Do not force a failed patch. The
existing Ninja build, compiler tools and linked libraries must still be available; it does not
download or reinstall dependencies. On APFS the copy can share disk blocks, but on other volumes
or when cloning is unavailable it may require substantial extra free space.

### 4. Launch and test

The updater prints the new app path. Double-click the new `eboot.app` in Finder. Mouse controls are
enabled by default unless you previously disabled them in Settings. Press **Cmd + ,** to toggle
**Enable mouse controls (experimental)**, then OK. Keep Remember checked to save your choice.

Click inside the game to capture the mouse. Press F8 (Fn+F8 if needed) to release it. The mouse
controls are detailed in [Experimental keyboard and mouse mode](#experimental-keyboard-and-mouse-mode).

Your old and new apps use the same PS4Recomp save directory; back up your saves before testing.
If anything fails, keep your original build and report the updater's error output in Issues.
### 5. Delete the old build after testing (optional)

Once the updated app launches correctly, your existing saves are accessible, and gameplay and controls
work as expected, you can remove the original `~/Downloads/TLOU_Mac_Build` folder to reclaim storage.
Move it to the Trash in Finder and test the updated app again before emptying the Trash. If the updated
app stops working, restore the original folder. Your saves are stored separately in
`~/Library/Application Support/PS4Recomp/saves/` and are not deleted with the old build folder.

**Keep the entire updated build folder** (normally `~/Downloads/TLOU_Mac_Build_v2`), including
`eboot.app`, `runtime/`, `build.ninja` and the `code_*.o` files, for future supported incremental
updates. When following future update instructions, specify the actual folder of your retained updated
build instead of the original default folder.

## Playing

- **First launch:** a settings window opens. Leave **PS4 Pro mode off** (the tested setting). Open the settings
  again with `Cmd + ,` in the game, or by holding **Option** while it starts.
- **Controllers:** game controllers are detected automatically.
- **Saves** live outside the app, so rebuilding or deleting the app does not delete them:
  `~/Library/Application Support/PS4Recomp/saves/`
- **Updating this project:** see [Updating an existing build](#updating-an-existing-build). Keep the old build until the new one works.

<details>
<summary><b>Keyboard controls</b> (if you have no controller)</summary>

| Action | Key |
|---|---|
| Move | `W` `A` `S` `D` |
| Camera and aim | Arrow keys |
| Cross (jump, confirm) | `Space` |
| Square / Triangle / Circle | `F` / `T` / `G` |
| L1 / R1 | `Q` / `E` |
| L2 / R2 | Left `Shift` / Right `Shift` |
| L3 / R3 | Left `Option` / Right `Option` |
| D-pad (left, up, down, right) | `1` `2` `3` `4` |
| Pause menu | `Escape` |
| Quit | `Cmd + Q` |

</details>

## Experimental keyboard and mouse mode

This configurable runtime mode translates mouse movement into the virtual DualShock 4 right stick.
It does not modify the game executable or implement direct PC-style aiming. The game's controller
turn-speed limit and response curve still apply, and the first-stage sensitivity is fixed.

Open the **newly rebuilt** app normally from Finder. Mouse controls are enabled by default.
Use **Cmd + ,** → **Enable mouse controls (experimental)** → OK to enable or disable them
without restarting. Keep Remember checked to save your preference for future launches.

Advanced users may still set `PS4_MOUSE_PAD=0` or `PS4_MOUSE_PAD=1` when launching the
executable directly from Terminal. These launch overrides lock the setting for that run.
The explicit legacy `PS4_MOUSE=1` mode also locks this setting unless the pad mode is
explicitly selected at launch.

- Click inside the focused game view to capture the pointer. The first click only captures it.
- Move the mouse to look around; left-click is R2 (fire), right-click is L2 (aim).
- WASD and the existing keyboard mappings remain unchanged.
- Press F8 (Fn+F8 if needed) to free the pointer. Click in the game again to recapture.
- Switching apps, opening the settings sheet or closing the game releases capture and clears
  held virtual input. Turning mouse controls off also clears capture; the controller and keyboard remain available.
- Physical controller inputs are still accepted. While mouse movement is active, it takes
  precedence on the right stick; at rest, the existing controller/keyboard axes are retained.
- This mode takes precedence over `PS4_MOUSE=1` if both variables are set. They are different
  interfaces: `PS4_MOUSE` exposes a PlayStation mouse device, while `PS4_MOUSE_PAD` supplies
  virtual controller input independently of that device.
- Scroll wheel, extra buttons, remappable controls and native camera aiming are not part of
  this stage.

The conversion and mouse API have host regression tests. Basic mouse support has been confirmed
in-game on an Apple Silicon MacBook Air M4. Further testing and sensitivity tuning are still
needed before treating this as a stable feature.

## Advanced

<details>
<summary><b>Aiming blur (depth of field)</b></summary>

The default strength is `0`, which removes the extra blur on distant objects while aiming. Double-clicking the
app always uses this default.

| Value | Effect |
|---|---|
| `0` | No extra blur (default) |
| `0.3` | A light blur |
| `1` | The game's original blur |

Environment variables are not passed on by `open`, so start the app from Terminal to change it:

```bash
cd "$HOME/Downloads/TLOU_Mac_Build/eboot.app/Contents/MacOS"
PS4_GNM_DOF_STRENGTH=1 ./eboot
```
Use the path you found in Step 7 if your app is somewhere else.

</details>

<details>
<summary><b>Shader replacement hook (for debugging)</b></summary>

Set `PS4_GNM_MSL_PATCH_DIR` to a folder of replacement Metal shaders named `<hash>.metal`:

```bash
cd "$HOME/Downloads/TLOU_Mac_Build/eboot.app/Contents/MacOS"
PS4_GNM_MSL_PATCH_DIR="/path/to/shader-folder" ./eboot
```
When a replacement is used, the app prints a line starting with `[gnm-patch] using`. Most people can skip this.

</details>

## Troubleshooting

<details>
<summary><b><code>command not found: brew</code></b></summary>

Homebrew isn't installed, or Terminal hasn't picked it up. Install it from <https://brew.sh/>, run the "Next
steps" commands it prints, then close and reopen Terminal.
</details>

<details>
<summary><b><code>command not found: go</code>, <code>cmake</code> or <code>ninja</code></b></summary>

Run `brew install git go cmake ninja freetype ffmpeg`, restart Terminal and check the version command again.
</details>

<details>
<summary><b><code>make cli</code> fails</b></summary>

Make sure the Xcode command line tools are installed and `cmake --version` works. Read the **first** error in
the output, and don't continue until the tool builds.
</details>

<details>
<summary><b>No PKG found, or several PKGs found</b></summary>

Check that the PKG is directly inside `~/Downloads`, that its name contains `CUSA00552` and that it ends in
`.pkg`. If there are several matches, move the extra ones out of Downloads. Never rename a different game
version to make it look like the right one.
</details>

<details>
<summary><b>The decrypted folder is missing</b></summary>

The extraction didn't produce the expected output. Check the tool's output, that the PKG is the right one, your
free disk space, and that the command finished. Don't continue until the folder exists.
</details>

<details>
<summary><b><code>./bin/ps4-recomp</code> does not exist</b></summary>

Go to the project folder (`cd ~/Downloads/TLOU-PS4Recomp`) and run `./scripts/build.sh` again. If it fails, read
the first error.
</details>

<details>
<summary><b>The app wasn't created</b></summary>

Run `ls -lah "$HOME/Downloads/TLOU_Mac_Build"` and read the build output for errors. An existing output folder
does not prove the app was built.
</details>

<details>
<summary><b>Crashes, glitches or poor performance</b></summary>

Compatibility and performance are still under development. Make sure **PS4 Pro mode is off**, plug the Mac into
power, close other apps, and try turning **MetalFX** on or off in the settings. The first minutes after a new
build are slower while shaders are prepared.

When you report a problem, please include your Mac model and chip, RAM, macOS version, game version, the exact
error or visual problem and when it happens. **Never attach game files.**
</details>

## Known limitations

- Testing was done with the setup listed under [Tested configuration](#tested-configuration). Other game
  versions are not known to work.
- Performance and compatibility vary between Apple Silicon Macs.
- Not every game feature or rendering effect is guaranteed to work.
- A successful build does not guarantee a game without crashes or graphical problems.
- This is an ongoing community project.

## Credits and licensing

This project is based on [PS4Recomp](https://github.com/wie-project/PS4Recomp) and adds changes for
The Last of Us Remastered.

- Original project and tooling: PS4Recomp
- Game developer: Naughty Dog. Publisher: Sony Interactive Entertainment
- PKG extraction tool: ps4-pkg-tools

The repository is licensed under **GPL-2.0**, see [`LICENSE`](LICENSE). Third-party tools and dependencies may
have their own licenses. This project is not affiliated with, endorsed by, or associated with Sony Interactive
Entertainment or Naughty Dog.

> [!CAUTION]
> Do not upload, share or distribute copyrighted PS4 game files, firmware, keys or game assets. Use only your
> own legally obtained game dumps and follow the laws that apply to you.
