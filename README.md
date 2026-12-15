# The Last of Us Remastered — Native macOS Port

A macOS Apple Silicon port of **The Last of Us Remastered (PS4)** using PS4Recomp.

This project aims to run the game as a native macOS application using Apple Metal, rather than relying on a PlayStation emulator.

**Tested configuration**
- Game: The Last of Us Remastered
- Title ID: `CUSA00552`
- Game version: **1.00**
- Platform: macOS
- Architecture: Apple Silicon
- Graphics API: Metal
- Tested on: M4 MacBook Air

> **Important:** You must provide your own legally obtained PS4 game files. This repository does not include the game, copyrighted assets, or PlayStation firmware.

---

## 1. What does this project do?

PS4Recomp translates parts of the PS4 game's executable into code that can run on other platforms.

This fork contains fixes and adjustments specifically tested with The Last of Us Remastered.

### Changes in this fork

- Fixed rainbow streaks and visual artifacts when aiming.
- Fixed an issue in the depth-of-field blur shader.
- Added an environment variable to control depth-of-field strength.
- Added a shader replacement hook for debugging and testing.

### Depth-of-field control

You can adjust the depth-of-field effect using:

```bash
PS4_GNM_DOF_STRENGTH=0
```

Values:
- `0` — disables the additional depth-of-field blur.
- `1` — restores the original blur strength.

The default value is `0`.

---

## 2. Requirements

You need:

- A Mac with Apple Silicon.
- macOS.
- Xcode Command Line Tools.
- Homebrew.
- Your own PS4 copy of The Last of Us Remastered, dumped from your console.
- The game's PS4 PKG file.

Install the required development tools:

```bash
xcode-select --install
```

Install Homebrew if it is not already installed, then install the dependencies:

```bash
brew install git go cmake ninja freetype ffmpeg
```

---

## 3. Download this project

Open Terminal and run:

```bash
cd ~/Downloads

git clone --recursive https://github.com/Liawyer/TLOU-Remastered-Mac.git TLOU-PS4Recomp

cd ~/Downloads/TLOU-PS4Recomp

git submodule update --init --recursive
```

This downloads the project and its required submodules.

---

## 4. Extract and decrypt your PS4 game

The game must be extracted before it can be used with PS4Recomp.

We will use `ps4-pkg-tools`.

### Download the PKG tool

Open a new Terminal window and run:

```bash
cd ~/Downloads

git clone --recursive https://github.com/xXJSONDeruloXx/ps4-pkg-tools.git

cd ~/Downloads/ps4-pkg-tools
```

Install CMake:

```bash
brew install cmake
```

Build the command-line tool:

```bash
make cli
```

### Decrypt the game

Make sure your PS4 game PKG file is inside your Downloads folder.

Run:

```bash
cd ~/Downloads/ps4-pkg-tools

PKG="$(find "$HOME/Downloads" -maxdepth 1 -type f -name '*CUSA00552*.pkg' -print -quit)"

if [ -z "$PKG" ]; then
    echo "ERROR: Could not find the CUSA00552 PKG file in Downloads."
else
    ./build/ps4-pkg-tool "$PKG" "$HOME/Downloads/TLOU_Decrypted"
fi
```

The tool will extract and decrypt the game into:

```text
~/Downloads/TLOU_Decrypted/CUSA00552
```

**You do not need to create the `CUSA00552` folder yourself.** The tool creates it automatically.

The resulting game directory should contain the extracted game files, including the executable and required game data.

---

## 5. Build PS4Recomp

Return to the project directory:

```bash
cd ~/Downloads/TLOU-PS4Recomp
```

Build the project:

```bash
./scripts/build.sh
```

After the build completes, check that the executable exists:

```bash
./bin/ps4-recomp version --json
```

---

## 6. Generate the macOS application

Run the following command:

```bash
./bin/ps4-recomp build "$HOME/Downloads/TLOU_Decrypted/CUSA00552" \
    -o "$HOME/Downloads/TLOU_Mac_Build" \
    --standalone
```

This uses the decrypted game directory as input and generates a standalone macOS application.

The output will be placed in:

```text
~/Downloads/TLOU_Mac_Build
```

The `--standalone` option tells PS4Recomp to generate a self-contained application bundle.

The generated application is built from your own game files. It does not contain a copy of the original PS4 game for redistribution.

---

## 7. Run the game

Once the build has completed, locate the generated `.app` application inside:

```text
~/Downloads/TLOU_Mac_Build
```

Open the application to launch the game.

If macOS blocks the application because it is not signed by an identified developer, check the macOS security prompt in System Settings before deciding whether to allow it.

---

## 8. Shader debugging

This fork includes a shader replacement hook.

To use it, set:

```bash
PS4_GNM_MSL_PATCH_DIR=/path/to/shader/folder
```

The folder should contain replacement Metal shader files named using their corresponding shader hashes:

```text
shader-folder/
├── shader_hash_1.metal
├── shader_hash_2.metal
└── ...
```

When a matching shader is found, the application logs:

```text
[gnm-patch] using ...
```

This feature is intended for shader debugging and experimentation.

---

## 9. Known limitations

- Testing has been performed with The Last of Us Remastered, Title ID `CUSA00552`, version **1.00**.
- Compatibility with other game versions has not been established.
- Performance and compatibility may vary between Apple Silicon Macs.
- Not every game feature or rendering effect is guaranteed to work correctly.
- This is an ongoing project.

---

## 10. Credits and licensing

This project is based on PS4Recomp and includes modifications for The Last of Us Remastered.

- Original project: PS4Recomp
- Game developer: Naughty Dog
- Publisher: Sony Interactive Entertainment

This project is not affiliated with, endorsed by, or associated with Sony Interactive Entertainment or Naughty Dog.

The project is licensed under **GPL-2.0**. See the repository's license file for the applicable terms.

**Please do not upload, share, or distribute copyrighted PS4 game files.** Users must supply their own legally obtained game dumps.
