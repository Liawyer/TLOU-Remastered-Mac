# The Last of Us Remastered on Apple Silicon Mac

### A native macOS build powered by PS4Recomp

Play **The Last of Us Remastered (CUSA00552)** on your Apple Silicon Mac!

This project is a personal fork of [wie-project/PS4Recomp](UPSTREAM_REPOSITORY_URL), an ahead-of-time PlayStation 4 recompiler that converts PS4 programs into native applications for Apple Silicon Macs.

This fork focuses specifically on The Last of Us Remastered, introducing fixes for graphical issues and additional customisation options.

The objective is simple: make it easier for Mac users to build and play The Last of Us Remastered without needing a traditional emulator or Windows installation.

**You don't need to be a programmer to follow this guide.** I'll walk you through the process, including downloading the project, preparing your game files, using Terminal, and generating the final Mac application.

> **IMPORTANT:** This repository does not contain any game files. You must provide your own legally obtained copy of the game, dumped from your own PS4 console. No copyrighted game files or decryption keys are distributed here.

This project is not affiliated with or endorsed by Sony Interactive Entertainment or Naughty Dog.

---

# TABLE OF CONTENTS

1. [Before You Start](#1-before-you-start)
2. [Preparing Your Game Files](#2-preparing-your-game-files)
3. [Downloading the Project](#3-downloading-the-project)
4. [Installing Required Tools](#4-installing-required-tools)
5. [Opening Terminal](#5-opening-terminal)
6. [Building PS4Recomp](#6-building-ps4recomp)
7. [Building The Last of Us Remastered](#7-building-the-last-of-us-remastered)
8. [Launching the Game](#8-launching-the-game)
9. [Customising Depth-of-Field Blur](#9-customising-depth-of-field-blur)
10. [Troubleshooting](#10-troubleshooting)
11. [Tested Hardware](#11-tested-hardware)
12. [Technical Changes](#12-technical-changes)
13. [Credits and License](#13-credits-and-license)

---

# 1. Before You Start

Let's make sure you have everything required.

### 1.1 Compatible Mac

This project is intended for Apple Silicon Macs.

Compatible processor families include:

- Apple M1
- Apple M2
- Apple M3
- Apple M4

However, the only configuration currently tested by the author is an M4 MacBook Air.

Other Macs have not yet been verified, and performance may vary depending on your processor, RAM, and cooling capabilities.

### 1.2 Your own copy of The Last of Us Remastered

You will need your own legally obtained PS4 game dump.

| Requirement | Details |
|---|---|
| Game | The Last of Us Remastered |
| Title ID | CUSA00552 |
| Tested game update | 1.11 |
| Required input | Properly extracted and decrypted game files |

### 1.3 Storage space

The resulting application can be extremely large.

Make sure you have sufficient free storage for:

- The original game files.
- Required development tools.
- The recompiler.
- The generated macOS application.

### 1.4 Internet connection

You'll need internet access to download the repository and install its required dependencies.

---

# 2. Preparing Your Game Files

**This is an important step. Do not skip it.**

PS4Recomp cannot simply take an original `.pkg` installation package and turn it into a Mac application.

You first need to prepare a properly extracted and decrypted game dump.

## 2.1 What is a PKG file?

PS4 games distributed digitally commonly use the `.pkg` format.

Think of a PKG file as an installation package containing the game's executable and resources.

However, the contents may be encrypted.

Simply extracting the archive is not necessarily enough to obtain usable game files.

## 2.2 What do you need?

You need:

- Your own legally obtained copy of The Last of Us Remastered.
- The corresponding game update, where applicable.
- The appropriate decryption material for your own game dump.
- A compatible PS4 extraction and decryption workflow.

The exact procedure depends on whether your source is a disc dump or a digital PKG backup, as well as the PS4 firmware and dump format.

Use the documented procedures for your own console and game files. Do not use random decryption keys or game dumps downloaded from third-party websites.

## 2.3 Extracting and decrypting the PKG

Your objective is to turn your own game package into a usable, decrypted game directory.

Keep in mind:

- Extracting a PKG archive does not necessarily decrypt its contents.
- Renaming a PKG file does not decrypt it.
- The original PKG file is not the input directory expected by the build command.
- You must have the actual decrypted game files.

Do not proceed until your game files are properly prepared.

## 2.4 Check your game folder

Once you have prepared your game dump, place it somewhere easy to access.

For example:

```text
Downloads/
    CUSA00552/
        (decrypted game files)
```

The folder should contain the actual game data, not just the original `.pkg` file.

**Required game:** The Last of Us Remastered, CUSA00552.

**Tested update:** 1.11.

---

# 3. Downloading the Project

Let's get the recompiler onto your Mac.

## Step 1. Open the GitHub repository

Open this repository's GitHub page.

Find the green **Code** button.

Click it and select **Download ZIP**.

[Add screenshot: GitHub Code button and Download ZIP option]

## Step 2. Extract the downloaded ZIP

1. Open your Downloads folder.
2. Find the downloaded ZIP file.
3. Double-click it.
4. Wait for macOS to extract it.

You should now have a folder containing the project files.

## Step 3. Locate the project folder

Open the extracted folder.

You should find files and directories such as:

```text
Project/
    scripts/
    3rdparty/
    UPSTREAM_README.md
    LICENSE
```

The exact contents may vary depending on the repository version.

Keep this folder in Downloads for the following instructions.

---

# 4. Installing Required Tools

Before building the recompiler, you need to install its dependencies.

Don't worry if you don't understand what these tools do. Just follow the original installation instructions.

## Step 1. Open UPSTREAM_README.md

Inside the downloaded project folder, locate:

`UPSTREAM_README.md`

Open it.

This is the original PS4Recomp README and contains the build prerequisites and dependency installation instructions.

Follow the instructions under its build prerequisites section.

[Add screenshot: UPSTREAM_README.md]

## Step 2. Install all required dependencies

Make sure you have installed every dependency required by the upstream project.

Do not skip anything.

These tools are necessary for compiling the recompiler and generating the final application.

**Note:** You only need to install these dependencies once, unless the upstream project changes its requirements.

---

# 5. Opening Terminal

Now we'll start building the project.

Terminal is an application built into macOS. It allows you to give your Mac instructions using text commands.

You don't need to understand programming to follow the commands in this guide.

## Step 1. Open Terminal

Press:

`Command (⌘) + Space`

This opens Spotlight Search.

Type:

`Terminal`

Press Enter.

[Add screenshot: Opening Terminal through Spotlight]

A window containing text will appear.

That's Terminal!

## Step 2. Open the project folder in Terminal

Instead of manually typing the location of your project folder, we'll use a much easier method.

1. Type the following into Terminal:

```bash
cd 
```

2. Make sure there is a space after `cd`.
3. Open Finder.
4. Navigate to Downloads.
5. Find the extracted project folder.
6. Drag the entire folder into the Terminal window.
7. Press Enter.

That's it!

Terminal is now working inside your project folder.

[Add screenshot: Dragging the project folder into Terminal]

---

# 6. Building PS4Recomp

Now we can compile the recompiler.

## Step 1. Copy the command

Copy this command:

```bash
./scripts/build.sh
```

## Step 2. Paste it into Terminal

Click inside the Terminal window.

Paste the command and press Enter.

Your Mac will now start compiling PS4Recomp.

[Add screenshot: Build script executing]

## Step 3. Wait for completion

The compilation process may take some time.

You may see a lot of text appearing in Terminal. This is completely normal.

**Do not close Terminal or interrupt the process while it is running.**

Once the process finishes, Terminal should return to its normal command prompt.

If an error appears, save the complete error message before attempting anything else.

---

# 7. Building The Last of Us Remastered

This is the main step.

We will now use PS4Recomp to process your game files and generate the native macOS application.

## Step 1. Locate your game folder

Find the decrypted CUSA00552 folder you prepared earlier.

For this example, we'll assume it is located in Downloads:

```text
Downloads/CUSA00552
```

If your folder is somewhere else, that's fine.

## Step 2. Enter the build command

If your game folder is inside Downloads, copy this command:

```bash
./bin/ps4-recomp build ~/Downloads/CUSA00552 -o ~/Downloads/TLOU_Native_Build --standalone
```

Paste it into Terminal and press Enter.

### What if my game folder is somewhere else?

No problem. You can let macOS insert the folder location automatically.

1. Type:

```bash
./bin/ps4-recomp build 
```

2. Leave a space after `build`.
3. Open Finder.
4. Drag your decrypted game folder into Terminal.
5. Continue typing:

```bash
 -o ~/Downloads/TLOU_Native_Build --standalone
```

6. Press Enter.

Your final command should resemble:

```bash
./bin/ps4-recomp build /Users/YourName/Downloads/CUSA00552 -o ~/Downloads/TLOU_Native_Build --standalone
```

Your username and folder location will be different.

[Add screenshot: Correctly assembled build command]

## Step 3. Wait for the game to compile

PS4Recomp will now process your game files and generate the macOS application.

Depending on your hardware and game files, this process can take a considerable amount of time.

Your Mac may become warm during compilation.

This is normal during intensive processing.

**Important:**

- Keep your Mac connected to power.
- Do not close Terminal.
- Do not interrupt the compilation.
- Avoid putting your Mac to sleep.

Wait until the process finishes.

---

# 8. Launching the Game!

If everything worked correctly, you should now have your very own native macOS application.

## Step 1. Open Downloads

Open Finder.

Navigate to your Downloads folder.

## Step 2. Open the output folder

Find:

`TLOU_Native_Build`

Open it.

## Step 3. Find eboot.app

Inside the folder, locate:

`eboot.app`

This is your generated macOS application.

Double-click it to launch the game!

[Add screenshot: eboot.app in Finder]

You can also move the application to another location if you prefer.

**Congratulations! You've successfully built The Last of Us Remastered for your Apple Silicon Mac.**

---

# 9. Customising Depth-of-Field Blur

This fork includes an optional setting that allows you to adjust the strength of the game's depth-of-field effect.

In simple terms, depth-of-field is a graphical effect that blurs certain parts of the image.

The default setting in this fork is:

```text
PS4_GNM_DOF_STRENGTH=0
```

This removes the additional depth-of-field blur.

If you prefer the original game's appearance, you can restore it.

## Restore the original blur

1. Open Terminal.
2. Enter:

```bash
cd ~/Downloads/TLOU_Native_Build
```

3. Press Enter.
4. Enter:

```bash
PS4_GNM_DOF_STRENGTH=1 ./eboot
```

5. Press Enter.

The game will now launch with the original depth-of-field strength.

## Available settings

| Value | Effect |
|---|---|
| 0 | No additional depth-of-field blur |
| 0.25 | 25% strength |
| 0.5 | 50% strength |
| 0.75 | 75% strength |
| 1 | Original game strength |

You can experiment with different values to find the appearance you prefer.

---

# 10. Troubleshooting

Having trouble? Here are some common problems.

## Problem 1. Terminal says Permission Denied

Try:

```bash
chmod +x ./scripts/build.sh
```

Then run:

```bash
./scripts/build.sh
```

## Problem 2. Terminal says No Such File or Directory

This usually means Terminal cannot find the file or folder.

Check:

- Are you inside the correct project folder?
- Did you extract the downloaded ZIP?
- Does your game folder exist?
- Did you enter the correct folder location?

## Problem 3. The build script fails

Make sure all the dependencies listed in `UPSTREAM_README.md` have been installed.

If the problem continues, save the complete Terminal error.

## Problem 4. The game does not launch

Check:

- Did the compilation finish successfully?
- Does `eboot.app` exist?
- Did you use the correct game dump?
- Is macOS reporting an application launch or security error?

## Problem 5. Graphical glitches

If you encounter graphical issues, please report:

- Your Mac model and processor.
- Installed RAM.
- macOS version.
- Game update version.
- A screenshot or recording of the issue.
- Relevant Terminal output.

This information will help reproduce and investigate the problem.

---

# 11. Tested Hardware

The current tested configuration is:

| Component | Configuration |
|---|---|
| Mac | MacBook Air |
| Processor | Apple M4 |
| Operating system | macOS |
| Game | The Last of Us Remastered |
| Title ID | CUSA00552 |
| Game update | 1.11 |
| Graphics API | Metal |

Other Apple Silicon Macs have not yet been fully tested.

If you successfully build the game on an M1, M2, M3, or another M4 Mac, please share your results!

---

# 12. Technical Changes

This section is intended for developers and anyone interested in the technical modifications.

## 12.1 Rainbow streaks when aiming — Fixed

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

## 12.2 Adjustable depth-of-field strength

Introduces:

`PS4_GNM_DOF_STRENGTH`

This environment variable scales the blur radius of The Last of Us Remastered's depth-of-field passes.

The default value is 0.

A value of 1 restores the original game's blur strength.

## 12.3 Metal shader debugging

Introduces:

`PS4_GNM_MSL_PATCH_DIR`

This allows developers to replace generated Metal shaders during testing.

The specified directory should contain replacement shader files named using their corresponding hashes:

`<hash>.metal`

When a replacement is loaded, the application logs:

`[gnm-patch] using ...`

This functionality is intended for shader experiments and debugging.

---

# 13. Credits and License

This project is a personal fork of [wie-project/PS4Recomp](UPSTREAM_REPOSITORY_URL).

All credit for the original recompiler and its underlying technologies belongs to their respective authors and contributors.

This fork only introduces the modifications documented above.

Licensed under **GNU General Public License v2 (GPL-2.0)**. See `LICENSE` for details.

This project is not affiliated with, endorsed by, or associated with Sony Interactive Entertainment or Naughty Dog.

No copyrighted game files or decryption keys are included or distributed.

---

# Need Help?

If something doesn't work, don't hesitate to open an issue.

Please include:

1. Your Mac model.
2. Your macOS version.
3. The step where you encountered the problem.
4. A screenshot of the error.
5. The relevant Terminal output.

If you've successfully built and launched the game, please share your hardware configuration and experience.

Testing on more Apple Silicon Macs will help improve compatibility and make this project better for everyone.

**Enjoy The Last of Us Remastered on your Mac!**
