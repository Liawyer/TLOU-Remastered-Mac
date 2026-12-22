#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Test a single retained-build call, without changing global dimensions or pitch.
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
my $anchor = <<'ASM';
    // 0x8e4416: MOV ESI, R15L
    mov w23, w15
    // 0x8e4419: MOV EDX, R14L
    mov w22, w14
    // 0x8e441c: CALL .+708559
ASM
my $pos = index($asm,$anchor);
die "Unrecognised call site\n" if $pos < 0 || $pos != rindex($asm,$anchor)
    || substr($asm,$pos+length($anchor),240) !~ /^\s*sub x26, x26, #8\s+movz x16, #0x4421, lsl #0\s+movk x16, #0x8e, lsl #16\s+str x16, \[x28, x26\]\s+bl _fn_0x9913f0\s/
    || $asm =~ /L_tlou_keep_size/;
# w16 is overwritten before the call. SUB and CBNZ preserve condition flags.
my $guard = <<'ASM';
    sub w16, w23, #1920
    cbnz w16, L_tlou_keep_size
    sub w16, w22, #1080
    cbnz w16, L_tlou_keep_size
    mov w23, #960
    mov w22, #540
L_tlou_keep_size:
ASM
substr($asm,$pos+length($anchor),0) = $guard;
my $n = ($draw =~ s/const int bucket = vp\.width == 1280 && vp\.height == 720/const int bucket = vp.width == 960 && vp.height == 540/g);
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
dst="$HOME/Downloads/TLOU_540p_Test"
case "${1:-}" in
build)
    require_regular "$src/.caller-trace"
    ( TLOU_TEST_COPY=1 main "$src" "$dst" )
    touch "$dst/.size-test"
    echo "Use bash test_540p.sh run for this copy."
    ;;
run)
    require_regular "$dst/.size-test"
    cd "$dst/eboot.app/Contents/MacOS"
    unset PS4_NEO_MODE
    # Keep the previous display response fixed so only the setup call differs.
    export PS4_PRO=0 PS4_UPSCALE=off TLOU_PROBE=720 TLOU_TRACE_CALLERS=1
    export PS4RECOMP_DATA_DIR="$dst/size-data" PS4_SAVEDATA_DIR="$dst/size-data/saves"
    mkdir -p "$PS4_SAVEDATA_DIR"
    log="$(mktemp "$dst/scene.XXXXXX")"
    echo "Scene log $log"
    ./eboot 2>&1 | awk '/\[tlou-trace\].*return=|\[tlou-probe\]|\[videoout\] RegisterBuffers|[Ee]rror|[Ff]atal/ {print; fflush()}' | tee "$log"
    ;;
*) fail "Use build or run";;
esac
