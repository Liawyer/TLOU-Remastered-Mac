#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Test the shared size pair in a private copy of the unmodified trace build.
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd -P)/update_tlou.sh"

prepare_probe() {
    local draw=runtime/modules/libSceGnmDriver/ps4_gnm_draw inputs obj
    [ "$(pwd -P)" = "$1" ] && [ "$1" != "$2" ] || fail "Expected separate copy"
    require_regular code_124.s
    require_regular "$draw.mm"
    grep -Fxq 'build code_124.o: compile_s code_124.s' build.ninja || fail "Unknown assembly rule"
    grep -Fxq "build $draw.o: compile_mm $draw.mm" build.ninja || fail "Unknown draw rule"
    inputs="$(link_inputs build.ninja)"
    for obj in code_124.o "$draw.o"; do
        grep -Fxq "$obj" <<< "$inputs" || fail "Missing link input $obj"
    done
    perl - code_124.s "$draw.mm" <<'PERL'
use strict;
use warnings;
sub readfile {
    open my $f,'<',$_[0] or die $!;
    local $/;
    return scalar <$f>;
}
my ($asm,$draw) = map { readfile($_) } @ARGV;
use Digest::SHA qw(sha256_hex);
my $start = index($asm,'    // 0x8e4384:');
my $pos = index($asm,'    // 0x8e4393:');
die "Unsupported or previously modified size load\n"
    unless $start >= 0 && $pos > $start && $pos == rindex($asm,'    // 0x8e4393:')
    && sha256_hex(substr($asm,$start,$pos-$start)) eq '4080a122f3fd8015e1aefa78b64ae83929a31cec7c3592ffbc8d64ca9c36e625'
    && $asm !~ /L_tlou_/ && $asm =~ /bl _fn_0x9913f0\b/;
# Both guest loads completed. x19 is the guest struct offset, x28 the memory base.
# Use only scratch x16 (overwritten by the next call) and preserve NZCV.
my $guard = <<'ASM';
    sub w16, w15, #1920
    cbnz w16, L_tlou_shared_done
    sub w16, w14, #1080
    cbnz w16, L_tlou_shared_done
    add x16, x28, x19
    mov w15, #960
    mov w14, #540
    stp w15, w14, [x16, #36]
    dmb ish
L_tlou_shared_done:
ASM
substr($asm,$pos,0) = $guard;
my $stats = <<'DRAW';
            static thread_local unsigned counts[4] = {};
            const bool small = key.color[0].width == 960 && key.color[0].height == 540;
            const bool matching = vp.width == 960 && vp.height == 540 &&
                                  key.depth.width == 960 && key.depth.height == 540;
            const int bucket = small ? (matching ? 0 : 1) :
                (vp.width == 1920 && vp.height == 1080 ? 2 : 3);
DRAW
my $n = ($draw =~ s/^            static thread_local unsigned counts\[3\] = \{\};\n            const int bucket = vp\.width == 1280 && vp\.height == 720 \? 0 :\n +vp\.width == 1920 && vp\.height == 1080 \? 1 : 2;\n/$stats/gm);
die "Unknown draw probe\n" unless $n == 1;
for my $data ($asm,$draw) {
    my $path = shift @ARGV;
    open my $out,'>',$path or die $!;
    print $out $data or die $!;
    close $out or die $!;
}
PERL
    TARGETS=(code_124.o "$draw.o")
}
src="$HOME/Downloads/TLOU_720p_Trace"
dst="$HOME/Downloads/TLOU_540p_Shared"
case "${1:-}" in
build)
    require_regular "$src/.caller-trace"
    ( TLOU_TEST_COPY=1 main "$src" "$dst" )
    touch "$dst/.shared-test"
    echo "Use bash shared_540p.sh run for this copy."
    ;;
run)
    require_regular "$dst/.shared-test"
    cd "$dst/eboot.app/Contents/MacOS"
    unset PS4_NEO_MODE
    # Keep the previous display response fixed so the change is confined to the game's size pair.
    export PS4_PRO=0 PS4_UPSCALE=off TLOU_PROBE=720 TLOU_TRACE_CALLERS=1
    export PS4RECOMP_DATA_DIR="$dst/size-data" PS4_SAVEDATA_DIR="$dst/size-data/saves"
    mkdir -p "$PS4_SAVEDATA_DIR"
    log="$(mktemp "$dst/scene.XXXXXX")"
    echo "Scene log $log"
    ./eboot 2>&1 | awk '/\[tlou-trace\].*return=|\[tlou-probe\]|\[videoout\] RegisterBuffers|[Ee]rror|[Ff]atal/ {print; fflush()}' | tee "$log"
    ;;
*) fail "Use build or run";;
esac
