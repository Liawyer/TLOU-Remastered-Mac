#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Retained builds only. A display request is NOT evidence of scene resolution.
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd -P)/update_tlou.sh"

prepare_probe() {
    local video=runtime/modules/libSceVideoOut/ps4_videoout
    local draw=runtime/modules/libSceGnmDriver/ps4_gnm_draw
    [ "$(pwd -P)" = "$1" ] && [ "$1" != "$2" ] || fail "Expected a separate build copy."
    require_regular "$video.c"
    require_regular "$draw.mm"
    grep -Fxq "build $video.o: compile_c $video.c" build.ninja || fail "Unknown VideoOut build rule"
    grep -Fxq "build $draw.o: compile_mm $draw.mm" build.ninja || fail "Unknown GNM build rule"
    local inputs obj
    inputs="$(link_inputs build.ninja)"
    for obj in "$video.o" "$draw.o"; do
        grep -Fxq "$obj" <<< "$inputs" || fail "Missing link input $obj"
    done
    perl - "$video.c" "$draw.mm" <<'PERL'
use strict;
use warnings;
sub insert_before {
    my ($path,$anchor,$code) = @_;
    open my $in, '<', $path or die "$path: $!";
    local $/;
    my $s = <$in>;
    close $in;
    die "Unsupported or already patched $path\n" if index($s,'[tlou-probe]') >= 0
        || index($s,$anchor) < 0 || index($s,$anchor) != rindex($s,$anchor);
    substr($s,index($s,$anchor),0) = $code;
    open my $out,'>', $path or die "$path: $!";
    print $out $s or die $!;
    close $out or die $!;
}
insert_before($ARGV[0], "    status->refreshRate = 60;", <<'VIDEO');
    const char *probe = getenv("TLOU_PROBE");
    if (probe) {
        if (strcmp(probe, "720") == 0) {
            status->width = status->paneWidth = 1280;
            status->height = status->paneHeight = 720;
        }
        static int reported;
        if (!__atomic_exchange_n(&reported, 1, __ATOMIC_RELAXED))
            fprintf(stderr, "[tlou-probe] display query %ux%u\n", (unsigned)status->width, (unsigned)status->height);
    }
VIDEO
insert_before($ARGV[1], '        static const bool dump_draws = getenv("PS4_GNM_DUMP_DRAWS") != nullptr;', <<'DRAW');
        // Sample ordinary scene draws, excluding colour-only blits and UI.
        static const bool probe_scene = getenv("TLOU_PROBE") != nullptr;
        if (probe_scene && key.color[0] && key.depth) {
            static thread_local unsigned counts[3] = {};
            const int bucket = vp.width == 1280 && vp.height == 720 ? 0 :
                               vp.width == 1920 && vp.height == 1080 ? 1 : 2;
            const unsigned n = ++counts[bucket];
            if (n <= 3 || n % 50000 == 0)
                fprintf(stderr, "[tlou-probe] color=%lux%lu depth=%lux%lu viewport=%.0fx%.0f scissor=%lux%lu samples=%u\n",
                        (unsigned long)key.color[0].width, (unsigned long)key.color[0].height,
                        (unsigned long)key.depth.width, (unsigned long)key.depth.height,
                        vp.width, vp.height, (unsigned long)sc.width, (unsigned long)sc.height, n);
        }
DRAW
PERL
    TARGETS+=("$video.o" "$draw.o")
}

run_probe() {
    local mode="$1" base="$2" log
    case "$mode" in 720|1080) ;; *) fail "Use 720 or 1080";; esac
    [ -f "$base/.tlou-probe" ] || fail "Build the test copy first."
    cd "$base/eboot.app/Contents/MacOS"
    unset PS4_NEO_MODE
    export PS4_PRO=0 PS4_UPSCALE=off TLOU_PROBE="$mode"
    export PS4RECOMP_DATA_DIR="$base/probe-data"
    export PS4_SAVEDATA_DIR="$PS4RECOMP_DATA_DIR/saves"
    mkdir -p "$PS4_SAVEDATA_DIR"
    log="$(mktemp "$base/probe-$mode.XXXXXX")"
    echo "Probe log $log"
    ./eboot 2>&1 | awk '/\[tlou-probe\]|\[videoout\] RegisterBuffers/ { print; fflush() }' | tee "$log"
}

if [ "$#" = 2 ] && [ "$1" != build ]; then
    base="$(cd "$2" && pwd -P)"
    run_probe "$1" "$base"
elif [ "$#" = 3 ] && [ "$1" = build ]; then
    ( TLOU_TEST_COPY=1 main "$2" "$3" )
    touch "$3/.tlou-probe"
else
    fail "Usage: bash test_720p.sh build ORIGINAL NEW_DIRECTORY | bash test_720p.sh 1080|720 NEW_DIRECTORY"
fi
