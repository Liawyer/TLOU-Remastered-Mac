#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Trace the VideoOut boundary in a fresh clone of the previous 720p experiment.
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd -P)/update_tlou.sh"

prepare_probe() {
    local video=runtime/modules/libSceVideoOut/ps4_videoout inputs
    [ "$(pwd -P)" = "$1" ] && [ "$1" != "$2" ] || fail "Expected a separate copy"
    require_regular "$video.c"
    grep -Fxq "build $video.o: compile_c $video.c" build.ninja || fail "Unexpected VideoOut rule"
    inputs="$(link_inputs build.ninja)"
    grep -Fxq "$video.o" <<< "$inputs" || fail "VideoOut missing from link"
    perl - "$video.c" <<'PERL'
use strict;
use warnings;
my $path = shift;
open my $in, '<', $path or die $!;
local $/;
my $s = <$in>;
close $in;
die "Select a first-stage test copy\n" unless $s =~ /\[tlou-probe\]/ && $s !~ /tlou_caller/;
my $helper = <<'C';
#include <execinfo.h>
// The guest return PC identifies the continuation, not necessarily the resolution choice.
static void tlou_caller(GuestContext *ctx, const char *event, unsigned w, unsigned h, unsigned pitch) {
    if (!getenv("TLOU_TRACE_CALLERS")) return;
    uint64_t pc = 0;
    memcpy(&pc, ctx->mem_base + ctx->rsp, sizeof(pc));
    fprintf(stderr, "[tlou-trace] %s return=0x%llx size=%ux%u pitch=%u\n",
            event, (unsigned long long)pc, w, h, pitch);
    void *frames[14];
    int count = backtrace(frames, 14);
    char **names = backtrace_symbols(frames, count);
    if (names) {
        for (int i=1; i<count; i++) fprintf(stderr, "[tlou-trace] %s #%d %s\n", event, i, names[i]);
        free(names);
    }
}
C
my @hooks = (
 ['GetResolutionStatus', 'tlou_caller(ctx, "query", 0, 0, 0);'],
 ['SetBufferAttribute', 'tlou_caller(ctx, "attributes", width, height, pitch);'],
 ['RegisterBuffers', 'tlou_caller(ctx, "register", attr ? attr->width : 0, attr ? attr->height : 0, attr ? attr->pixelPitch : 0);']
);
for my $hook (@hooks) {
    my ($name,$call) = @$hook;
    my $anchor = "void shim_sceVideoOut$name(GuestContext *ctx) {";
    my $start = index($s,$anchor);
    die "Unsupported shim $name\n" if $start < 0 || $start != rindex($s,$anchor);
    my $pos = $name eq 'SetBufferAttribute' ? index($s,'    sceVideoOutSetBufferAttribute(attr,',$start)
            : $name eq 'RegisterBuffers' ? index($s,'    int32_t rc = sceVideoOutRegisterBuffers(',$start)
            : $start + length($anchor) + 1;
    die "Missing call $name\n" if $pos < 0 || $pos > index($s,"\n}",$start);
    substr($s,$pos,0) = "    static unsigned trace_count;\n    if (__atomic_fetch_add(&trace_count, 1u, __ATOMIC_RELAXED) < 3) $call\n";
}
my $loc = index($s,'void shim_sceVideoOut');
die "No VideoOut shims" if $loc < 0;
substr($s,$loc,0) = $helper;
open my $out,'>', $path or die $!;
print $out $s or die $!;
close $out or die $!;
PERL
    TARGETS=("$video.o")
}

src="$HOME/Downloads/TLOU_720p_Test"
dst="$HOME/Downloads/TLOU_720p_Trace"
case "${1:-}" in
build)
    require_regular "$src/.tlou-probe"
    ( TLOU_TEST_COPY=1 main "$src" "$dst" )
    touch "$dst/.caller-trace"
    echo "Launch this copy with bash trace_720p.sh run"
    ;;
run)
    require_regular "$dst/.caller-trace"
    cd "$dst/eboot.app/Contents/MacOS"
    unset PS4_NEO_MODE
    export PS4_PRO=0 PS4_UPSCALE=off TLOU_PROBE=720 TLOU_TRACE_CALLERS=1
    export PS4RECOMP_DATA_DIR="$dst/trace-data" PS4_SAVEDATA_DIR="$dst/trace-data/saves"
    mkdir -p "$PS4_SAVEDATA_DIR"
    log="$(mktemp "$dst/callers.XXXXXX")"
    echo "Trace log $log"
    ./eboot 2>&1 | awk '/\[tlou-trace\]|\[tlou-probe\] display|\[videoout\] RegisterBuffers/ {print; fflush()}' | tee "$log"
    ;;
*) fail "Use build or run";;
esac
