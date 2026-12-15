# The Last of Us Remastered on Apple Silicon Mac

### A native macOS port powered by PS4Recomp

Play **The Last of Us Remastered (CUSA00552)** on your Apple Silicon Mac!

This project is a personal fork of PS4Recomp, an ahead-of-time PlayStation 4 recompiler that translates PS4 programs into native applications for Apple Silicon Macs.

This fork focuses specifically on The Last of Us Remastered, introducing graphical fixes and additional customisation options.

The goal is simple: make it possible for Mac users to build and play The Last of Us Remastered without requiring Windows, a virtual machine, or a traditional emulator.

**You don't need to be a programmer to follow this guide.** Every required command is included below, from installing the necessary tools to extracting your game and generating the final macOS application.

> **IMPORTANT:** This repository does not contain any game files, copyrighted assets, or decryption keys. You must provide your own legally obtained game, dumped from your own PS4 console.

This project is not affiliated with or endorsed by Sony Interactive Entertainment or Naughty Dog.

---

# TABLE OF CONTENTS

1. Requirements
2. Preparing Your Game Files (PKG Extraction)
3. Installing Required Tools
4. Downloading the Project
5. Building PS4Recomp
6. Building The Last of Us Remastered
7. Launching the Game
8. Customising Depth-of-Field Blur
9. Troubleshooting
10. Tested Hardware
11. Technical Changes
12. Credits and License

---

# 1. Requirements

Before starting, make sure you have the following:

### 1.1 A compatible Mac

This project is designed for Apple Silicon Macs.

- M1
- M2
- M3
- M4

Only the M4 MacBook Air has currently been tested by the author. Other configurations are not yet verified.

### 1.2 Your own copy of The Last of Us Remastered

You will need a legally obtained PS4 game package or dump.

| Requirement | Details |
|---|---|
| Game | The Last of Us Remastered |
| Title ID | CUSA00552 |
| Tested game version | 1.00 |
| Required format | Extracted and decrypted game directory |

### 1.3 Storage space

The generated application can be extremely large.

Make sure you have sufficient free storage for the original game, development tools, and the resulting application.

### 1.4 Internet connection

You'll need internet access to download the required tools and project dependencies.

---

# 2. Preparing Your Game Files (PKG Extraction)

**This is probably the most important part of the entire process.**

PS4Recomp cannot directly convert an encrypted `.pkg` file into a Mac application.

First, we need to extract and decrypt the game package to obtain the actual game files.

Don't worry. We'll build a tool that does this for us.

## Step 2.1 — Understand what a PKG file is

A PS4 `.pkg` file is an installation package containing the game's executable, resources, and other data.

The contents are protected using PlayStation's package and filesystem encryption.

Simply extracting the archive is not necessarily enough. We need the decrypted game files.

## Step 2.2 — Install the PKG extraction tool

We'll use `ps4-pkg-tools`, a command-line utility that supports extracting and decrypting PS4 PKG packages.

First, open Terminal.

Copy and paste:

```bash
brew install cmake
```

Next, download the PKG extraction tool:

```bash
cd ~/Downloads

git clone --recursive https://github.com/xXJSONDeruloXx/ps4-pkg-tools.git
```

Enter the downloaded folder:

```bash
cd ~/Downloads/ps4-pkg-tools
```

Build the command-line application:

```bash
make cli
```

Wait for the compilation to finish.

Once completed, you should have the executable:

```text
build/ps4-pkg-tool
```

## Step 2.3 — Extract and decrypt your game

Locate your own legally obtained The Last of Us Remastered PKG file.

For this example, we'll assume it is located in Downloads.

Let's create a folder for the extracted game:

```bash
mkdir -p ~/Downloads/CUSA00552
```

Now run:

```bash
~/Downloads/ps4-pkg-tools/build/ps4-pkg-tool ~/Downloads/CUSA00552.pkg ~/Downloads/CUSA00552
```

**Important:** Replace `CUSA00552.pkg` with the actual filename of your game package.

If your PKG is somewhere else, you can drag it into Terminal after typing the beginning of the command, or use its complete file path.

The extraction tool will process the package, decrypt its contents where supported, and reconstruct the game directory.

Wait for extraction to finish.

## Step 2.4 — Verify the extracted game

We need to make sure the game executable is present.

Run:

```bash
find ~/Downloads/CUSA00552 -name eboot.bin -print
```

You should see the location of:

```text
eboot.bin
```

This is the main executable that PS4Recomp needs.

If the executable is inside a nested directory, use the directory containing `eboot.bin` as the input to the recompiler.

**If `eboot.bin` is missing, do not continue.** The game has not been extracted into the required structure.

## Step 2.5 — Game version

The currently tested configuration uses:

- Title ID: CUSA00552
- Game version: 1.00

This README documents the tested 1.00 build. Other updates have not been verified by the author.

---

# 3. Installing Required Tools

Now we need to prepare your Mac for compiling PS4Recomp.

We'll install everything directly through Terminal.

## Step 3.1 — Install Xcode Command Line Tools

Run:

```bash
xcode-select --install
```

macOS will display an installation window.

Click **Install** and wait for the installation to finish.

If macOS says the tools are already installed, you can continue.

## Step 3.2 — Install Homebrew

Homebrew is a package manager that makes installing development tools much easier.

Check whether you already have it:

```bash
brew --version
```

If Terminal displays a version number, skip the installation.

Otherwise, run:

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

On Apple Silicon Macs, if Homebrew asks you to configure your shell, run:

```bash
eval "$(/opt/homebrew/bin/brew shellenv)"
```

Verify the installation:

```bash
brew --version
```

## Step 3.3 — Install the required dependencies

Copy and paste:

```bash
brew install go cmake ninja freetype ffmpeg
```

This installs the development tools and libraries required by the recompiler.

Wait for Homebrew to finish.

## Step 3.4 — Verify the installations

Run:

```bash
go version
cmake --version
ninja --version
brew --version
```

If Terminal displays version information for these tools, you're ready to continue.

---

# 4. Downloading the Project

Now let's download this fork of PS4Recomp.

## Step 4.1 — Download the repository

Run the following command, replacing the repository URL with this project's actual GitHub clone URL:

```bash
cd ~/Downloads

git clone --recursive https://github.com/OWNER/REPOSITORY.git TLOU-PS4Recomp
```

The repository URL is the Git URL shown by the green Code button on this project's GitHub page.

The `--recursive` option downloads the required submodules along with the project.

## Step 4.2 — Enter the project folder

Run:

```bash
cd ~/Downloads/TLOU-PS4Recomp
```

Make sure all submodules are available:

```bash
git submodule update --init --recursive
```

Your project is now ready to build.

---

# 5. Building PS4Recomp

Now comes the actual compilation.

## Step 5.1 — Build the recompiler

Make sure Terminal is inside the project folder.

Run:

```bash
./scripts/build.sh
```

This script compiles PS4Recomp and its required components.

It builds the necessary libraries, prepares runtime assets, and generates the recompiler executable.

The process may take some time.

**Do not close Terminal or interrupt the build.**

## Step 5.2 — Verify the build

Once compilation finishes, run:

```bash
./bin/ps4-recomp version --json
```

You should receive version information in JSON format.

For example:

```json
{"event":"done","op":"version","result":{"version":"0.2.0"}}
```

The exact version information may differ depending on the repository revision.

If you receive a version response, the recompiler executable is available.

---

# 6. Building The Last of Us Remastered

We're finally ready to convert the game!

## Step 6.1 — Check your game directory

Make sure the decrypted game directory contains:

```text
eboot.bin
```

Along with the required game assets and resources.

For this guide, we're assuming the game is located at:

```text
~/Downloads/CUSA00552
```

## Step 6.2 — Run the build command

Copy and paste:

```bash
./bin/ps4-recomp build ~/Downloads/CUSA00552 -o ~/Downloads/TLOU_Native_Build --standalone
```

Press Enter.

PS4Recomp will now:

1. Read your decrypted game executable.
2. Analyse the game.
3. Recompile the supported PS4 instructions into native ARM64 code.
4. Translate supported graphics shaders into Metal.
5. Prepare the runtime and game resources.
6. Generate a standalone macOS application.

## Step 6.3 — Wait for compilation

This is the most time-consuming step.

Depending on your Mac and the game files, compilation can take a considerable amount of time.

Your Mac may become warm during the process.

This is normal during intensive compilation.

**Please do not:**

- Close Terminal.
- Shut down your Mac.
- Interrupt the process.
- Delete any generated files while compilation is running.

Wait until the process finishes.

---

# 7. Launching the Game!

If everything completed successfully, your Mac application should now be ready.

## Step 7.1 — Open the output folder

Open Finder.

Navigate to:

```text
Downloads/TLOU_Native_Build
```

## Step 7.2 — Find the application

Inside the folder, locate:

```text
eboot.app
```

This is your generated macOS application.

## Step 7.3 — Launch it!

Double-click:

`eboot.app`

The game should now launch on your Apple Silicon Mac.

You can move the application to another location if you prefer.

**Congratulations! You've successfully generated a native macOS build of The Last of Us Remastered.**

---

# 8. Customising Depth-of-Field Blur

This fork introduces an optional setting that allows you to adjust the game's depth-of-field blur.

The default value is:

```text
PS4_GNM_DOF_STRENGTH=0
```

This removes the additional depth-of-field blur.

If you prefer the original game's blur effect, you can restore it.

## Restore the original blur

Open Terminal and run:

```bash
cd ~/Downloads/TLOU_Native_Build
```

Then:

```bash
PS4_GNM_DOF_STRENGTH=1 ./eboot
```

The game will launch with the original blur strength.

## Available settings

| Value | Effect |
|---|---|
| 0 | No additional depth-of-field blur |
| 0.25 | 25% strength |
| 0.5 | 50% strength |
| 0.75 | 75% strength |
| 1 | Original game strength |

You can experiment with different values.

For example:

```bash
PS4_GNM_DOF_STRENGTH=0.5 ./eboot
```

---

# 9. Troubleshooting

## Problem 1 — Homebrew command not found

If Terminal says:

```text
command not found: brew
```

Run:

```bash
eval "$(/opt/homebrew/bin/brew shellenv)"
```

Then check:

```bash
brew --version
```

## Problem 2 — Permission denied

If the build script cannot execute, run:

```bash
chmod +x ./scripts/build.sh
```

Then:

```bash
./scripts/build.sh
```

## Problem 3 — Missing submodules

Run:

```bash
git submodule update --init --recursive
```

Then try building again.

## Problem 4 — Missing dependencies

Run:

```bash
brew install go cmake ninja freetype ffmpeg
```

Then restart the build.

## Problem 5 — PKG extraction fails

Check that:

- You are using a PS4 PKG.
- The file is complete and readable.
- The package is compatible with the extraction tool.
- You have sufficient storage.
- The extraction tool completed without reporting errors.

Do not assume that a successful archive extraction means all game contents have been decrypted.

## Problem 6 — eboot.bin cannot be found

Run:

```bash
find ~/Downloads/CUSA00552 -name eboot.bin -print
```

If no results appear, your game dump is not in the required structure.

## Problem 7 — Game build fails

Run:

```bash
./bin/ps4-recomp version --json
```

Check that the executable exists and that your game directory contains `eboot.bin`.

If the issue persists, preserve the complete Terminal output.

## Problem 8 — Game does not launch

Check:

- Was compilation completed successfully?
- Does `eboot.app` exist?
- Is your game dump the supported CUSA00552 version?
- Does macOS report an application or security error?

---

# 10. Tested Hardware

The current tested configuration:

| Component | Configuration |
|---|---|
| Mac | MacBook Air |
| Processor | Apple M4 |
| Operating system | macOS |
| Game | The Last of Us Remastered |
| Title ID | CUSA00552 |
| Game version | 1.00 |
| Graphics backend | Metal |

Other Apple Silicon configurations still require testing.

If you successfully build and run the game on another Mac, please share your results!

---

# 11. Technical Changes

This section describes the modifications introduced in this fork.

## 11.1 Rainbow streaks when aiming — Fixed

The original recompiler mishandled inline V# resource descriptors in certain depth-of-field shaders.

The shaders construct their descriptor using the program counter and OR the stride into dword 1:

```text
s_or_b32 s1, 0x00100000, s1
```

The recompiler's inline-V# handling subsequently zeroed that dword, removing the stride.

This caused the typed load's index term to disappear, resulting in incorrect table indexing, negative tap weights, and noise in the final blur calculation.

This fork fixes the underlying issue by preserving the OR'd stride bits.

Modified files:

- `3rdparty/gcn-recompiler/src/shader_recompiler/ir/passes/resource_discover_pass.cpp`
- `3rdparty/gcn-recompiler/src/shader_recompiler/ir/passes/resource.h`

The rainbow streaks no longer appear in the author's testing.

## 11.2 Adjustable depth-of-field strength

Introduces:

`PS4_GNM_DOF_STRENGTH`

This environment variable scales the blur radius of the game's depth-of-field passes.

The default value is 0.

A value of 1 restores the original blur strength.

## 11.3 Metal shader debugging

Introduces:

`PS4_GNM_MSL_PATCH_DIR`

This allows developers to replace generated Metal shaders during testing.

The specified directory should contain replacement shader files named after their corresponding hashes:

`<hash>.metal`

When a replacement is loaded, the application logs:

`[gnm-patch] using ...`

This functionality is intended for shader experimentation and debugging.

---

# 12. Credits and License

This project is a personal fork of [wie-project/PS4Recomp](https://github.com/wie-project/PS4Recomp).

The PKG extraction utility is based on the open-source `ps4-pkg-tools` project.

All credit for the original recompiler and its underlying technologies belongs to their respective authors and contributors.

This fork only introduces the modifications documented above.

Licensed under **GNU General Public License v2 (GPL-2.0)**. See `LICENSE` for details.

This project is not affiliated with or endorsed by Sony Interactive Entertainment or Naughty Dog.

No copyrighted game files or decryption keys are included or distributed.

---

# Need Help?

If something doesn't work, please open an issue in this repository.

Include:

1. Your Mac model and processor.
2. Installed RAM.
3. macOS version.
4. The step where the problem occurred.
5. A screenshot of the error.
6. Relevant Terminal output.

If you successfully build and launch the game, please share your hardware configuration and experience.

Testing on more Apple Silicon Macs will help improve compatibility.

**Enjoy The Last of Us Remastered on your Mac!**
