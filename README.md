The Last of Us Remastered — Native macOS Port

A community project exploring a native Apple Silicon macOS build of The Last of Us Remastered (PS4) using PS4Recomp.

The goal is to run the game as a macOS application using Apple Metal, rather than through a PlayStation emulator. This is a technical recompilation project, not an official port.

[!IMPORTANT]
You must supply your own legally obtained PS4 game dump. This repository does not include the game, copyrighted game assets, PlayStation firmware, or decryption keys.

Contents

* Tested configuration
* Before you start
* What this project changes
* Step 1 — Install prerequisites
* Step 2 — Download this project
* Step 3 — Build the PKG extraction tool
* Step 4 — Decrypt your game
* Step 5 — Build PS4Recomp
* Step 6 — Generate the macOS build
* Step 7 — Find and launch the application
* Optional — Shader debugging
* Troubleshooting
* Known limitations
* Credits and licensing

Tested configuration

Item	Tested configuration
Game	The Last of Us Remastered (PS4)
Title ID	CUSA00552
Game version	1.00
Platform	macOS
Architecture	Apple Silicon
Graphics API	Metal
Tested Mac	M4 MacBook Air

Important: This is the configuration reported as tested by the project. Other Apple Silicon Macs, macOS versions, game versions and RAM configurations have not necessarily been tested.

Before you start

You will need:

* A Mac with Apple Silicon.
* A supported macOS installation.
* An internet connection.
* A legally obtained PS4 dump of The Last of Us Remastered, Title ID CUSA00552, version 1.00.
* The corresponding PS4 .pkg file.
* Enough free disk space for the PKG, extracted game data, build files and generated application.

Check available space using:

df -h "$HOME/Downloads"

Folder layout

Purpose	Location
Project source	~/Downloads/TLOU-PS4Recomp
PKG extraction tool	~/Downloads/ps4-pkg-tools
Input PKG	Directly inside ~/Downloads
Decrypted game	~/Downloads/TLOU_Decrypted/CUSA00552
Generated build	~/Downloads/TLOU_Mac_Build

You do not need to create these folders manually unless explicitly instructed.

⸻

What this project changes

PS4Recomp translates parts of a PS4 game’s executable into code that can run on another platform.

This fork contains changes intended for The Last of Us Remastered.

Changes in this fork

* Fixes rainbow streaks and visual artifacts when aiming.
* Fixes an issue in the depth-of-field blur shader.
* Adds an environment variable to control depth-of-field strength.
* Adds a shader replacement hook for debugging and testing.

Depth-of-field control

The default depth-of-field strength is 0.

Value	Effect
0	Disables the additional depth-of-field blur
1	Restores the original blur strength

The variable is PS4_GNM_DOF_STRENGTH.

Example launch command:

PS4_GNM_DOF_STRENGTH=0 open "/path/to/your-generated-game.app"

Replace the example path with your actual application path.

⸻

Step 1 — Install prerequisites

1.1 Install Xcode Command Line Tools

Open Terminal and run:

xcode-select --install

If macOS says the tools are already installed, continue.

1.2 Install Homebrew

If Homebrew is not installed, follow the official instructions:

https://brew.sh/

Verify installation:

brew --version

If Terminal reports command not found: brew, follow the PATH instructions printed by the Homebrew installer.

1.3 Install dependencies

Run:

brew install git go cmake ninja freetype ffmpeg

Verify:

git --version
go version
cmake --version
ninja --version

Each command should print a version.

⸻

Step 2 — Download this project

Open Terminal and run:

cd ~/Downloads
git clone --recursive https://github.com/Liawyer/TLOU-Remastered-Mac.git TLOU-PS4Recomp
cd ~/Downloads/TLOU-PS4Recomp
git submodule update --init --recursive

This downloads the project and its required submodules.

If you already cloned the repository, do not clone it again. Instead run:

cd ~/Downloads/TLOU-PS4Recomp
git submodule update --init --recursive

Verify your location:

pwd

The path should end with:

/Downloads/TLOU-PS4Recomp

⸻

Step 3 — Build the PKG extraction tool

This guide uses ps4-pkg-tools.

Run:

cd ~/Downloads
git clone --recursive https://github.com/xXJSONDeruloXx/ps4-pkg-tools.git
cd ~/Downloads/ps4-pkg-tools

If you already downloaded the tool, skip the cloning command.

Build the command-line tool:

make cli

Wait for the build to finish successfully before continuing.

⸻

Step 4 — Decrypt your game

4.1 Place your PKG file in Downloads

Place your legally obtained game .pkg file directly inside:

~/Downloads

The filename must contain CUSA00552 and end in .pkg.

If you have multiple matching PKG files, move the extra files out of Downloads temporarily.

4.2 Run the extraction command

Copy and execute this entire block:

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

Do not close Terminal while extraction is running.

4.3 Verify the decrypted game

The tool should automatically create:

~/Downloads/TLOU_Decrypted/CUSA00552

You do not need to create the CUSA00552 folder yourself.

Verify that the directory exists:

test -d "$HOME/Downloads/TLOU_Decrypted/CUSA00552" \
  && echo "Game directory found." \
  || echo "ERROR: Game directory was not found. Check the extraction output."

Do not continue if the directory is missing.

⸻

Step 5 — Build PS4Recomp

Return to the project directory:

cd ~/Downloads/TLOU-PS4Recomp

Build the project:

./scripts/build.sh

Wait for compilation to finish.

Verify the executable:

test -x ./bin/ps4-recomp \
  && echo "PS4Recomp executable found." \
  || echo "ERROR: PS4Recomp executable was not created."

Check its version:

./bin/ps4-recomp version --json

A successful check should print JSON containing version information.

⸻

Step 6 — Generate the macOS build

First, verify the decrypted game directory:

test -d "$HOME/Downloads/TLOU_Decrypted/CUSA00552" \
  || { echo "ERROR: Decrypted game directory is missing. Complete Step 4 first."; exit 1; }

Generate the application:

cd ~/Downloads/TLOU-PS4Recomp
./bin/ps4-recomp build "$HOME/Downloads/TLOU_Decrypted/CUSA00552" \
    -o "$HOME/Downloads/TLOU_Mac_Build" \
    --standalone

The output directory will be:

~/Downloads/TLOU_Mac_Build

The --standalone option requests a standalone application build. It does not necessarily guarantee that every runtime dependency or external resource is embedded.

The generated application is based on your own game files.

⸻

Step 7 — Find and launch the application

After the build completes, locate the generated .app:

find "$HOME/Downloads/TLOU_Mac_Build" -maxdepth 4 -type d -name '*.app' -print

If a path is printed, open that exact application:

open "/actual/path/to/generated-game.app"

Replace the example path with the path returned by the previous command.

If no .app is found, review the build output for errors.

If macOS blocks the application

macOS may display a warning about an unidentified developer or an application that cannot be verified.

Only proceed if you trust the build and understand its origin. Review the warning in:

System Settings → Privacy & Security

Do not disable Gatekeeper globally just to bypass the warning.

⸻

Optional — Shader debugging

This fork includes a shader replacement hook.

Set PS4_GNM_MSL_PATCH_DIR to the folder containing replacement Metal shader files.

Example folder:

shader-folder/
├── shader_hash_1.metal
├── shader_hash_2.metal
└── ...

Example launch command:

PS4_GNM_MSL_PATCH_DIR="/path/to/shader-folder" \
open "/path/to/your-generated-game.app"

Replace the example paths with your actual paths.

When a matching shader is found, the application should log a message similar to:

[gnm-patch] using ...

This is an advanced debugging feature. Most users can skip this section.

⸻

Troubleshooting

command not found: brew

Homebrew is either not installed or its location is not in your shell’s PATH.

Install it from:

https://brew.sh/

Follow the post-install instructions.

command not found: go, cmake or ninja

Run:

brew install git go cmake ninja freetype ffmpeg

Restart Terminal and verify the relevant version command.

make cli fails

* Confirm Xcode Command Line Tools are installed.
* Verify CMake using cmake --version.
* Read the first actual error in the build output.
* Do not continue until the CLI build succeeds.

No PKG was found

* Confirm the PKG is directly inside ~/Downloads.
* Confirm the filename contains CUSA00552.
* Confirm the file extension is .pkg.
* Check that the file is not inside another folder.

Multiple PKG files were found

Move all but the correct game PKG out of Downloads and run the extraction command again.

Do not rename a different game version to make it appear to be version 1.00.

The decrypted folder is missing

The extraction did not produce the expected output.

Check:

* The PKG tool’s terminal output.
* Whether the input PKG is correct.
* Available disk space.
* Whether the extraction command completed successfully.

Do not continue until the directory exists.

./bin/ps4-recomp does not exist

Return to the project directory:

cd ~/Downloads/TLOU-PS4Recomp

Run:

./scripts/build.sh

If compilation fails, inspect the first error.

The generated .app is missing

Check the output directory:

ls -lah "$HOME/Downloads/TLOU_Mac_Build"

Review the build output for errors. The existence of the output folder does not prove that the application was generated successfully.

The application crashes or performs poorly

Compatibility and performance are still under development.

When reporting an issue, include:

* Mac model and chip.
* RAM configuration.
* macOS version.
* Game version.
* The exact error or visual issue.
* When the problem occurs.

These details are more useful than simply reporting that the game does not work.

⸻

Known limitations

* Testing has been performed with The Last of Us Remastered, Title ID CUSA00552, version 1.00.
* Compatibility with other game versions has not been established.
* Performance and compatibility may vary across Apple Silicon Macs.
* Not every game feature or rendering effect is guaranteed to work correctly.
* A successful build does not guarantee that the game will run without crashes or graphical issues.
* This is an ongoing community project.

Credits and licensing

This project is based on PS4Recomp and includes modifications for The Last of Us Remastered.

* Original project/tooling: PS4Recomp
* Game developer: Naughty Dog
* Publisher: Sony Interactive Entertainment
* PKG extraction tool: ps4-pkg-tools

This project is not affiliated with, endorsed by, or associated with Sony Interactive Entertainment or Naughty Dog.

The repository is licensed under GPL-2.0. See the LICENSE file for the applicable terms. Third-party tools and dependencies may have separate licenses.

Do not upload, share, or distribute copyrighted PS4 game files, firmware, keys or game assets. Users must supply their own legally obtained game dumps and comply with applicable laws.
