# The Last of Us Remastered on Apple Silicon (PS4Recomp fork)

A personal fork of [wie-project/PS4Recomp](https://github.com/wie-project/PS4Recomp), an
ahead-of-time recompiler that turns PlayStation 4 programs into native macOS (Apple Silicon) apps.
This fork is focused on **The Last of Us Remastered (CUSA00552)**. The original project's README is
kept as [`UPSTREAM_README.md`](UPSTREAM_README.md); build prerequisites are described there.

> This repository contains **no game files**. You need your own legally obtained game, dumped from
> your own console. It is not affiliated with or endorsed by Sony or Naughty Dog.

## What this fork changes

1. **Root-cause fix for rainbow streaks when aiming.**
   The depth-of-field blur shaders build their weight-table descriptor (V#) from the program counter
   and OR the stride into dword 1 (`s_or_b32 s1, 0x00100000, s1`). The recompiler's inline-V# handling
   zeroed that dword, so the stride was lost, the typed load's index term vanished, the table index
   wrapped, tap weights went negative and the final `1.0 / total` divide produced noise. The fix keeps
   the OR'd stride bits (`3rdparty/gcn-recompiler/src/shader_recompiler/ir/passes/resource_discover_pass.cpp`
   and `resource.h`).
2. **Optional depth-of-field strength.** `PS4_GNM_DOF_STRENGTH` (0 to 1) scales the blur radius of
   TLOU's depth-of-field passes. `0` (the default in this fork) removes the aiming blur, `1` is the
   game's original look.
3. **Debug hook.** `PS4_GNM_MSL_PATCH_DIR=<dir>` replaces a generated shader with
   `<dir>/<hash>.metal` and logs `[gnm-patch] using ...` (for shader experiments).

## Build

```bash
./scripts/build.sh
./bin/ps4-recomp build /path/to/CUSA00552 -o ~/Downloads/TLOU_Native_Build --standalone
```

Run the resulting `eboot.app`. To bring the original blur back for one run, start it from Terminal:

```bash
PS4_GNM_DOF_STRENGTH=1 ./eboot
```

## Tested on

Apple M4 MacBook Air, macOS, game dump CUSA00552 with update 1.11. The streaks are gone in the
author's testing. Not tested on other games or Macs.

## License and credits

GNU General Public License v2, see [`LICENSE`](LICENSE). All credit for the recompiler goes to the
PS4Recomp authors and the projects it builds on; this fork only adds the changes listed above.
