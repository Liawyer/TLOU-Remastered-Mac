#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Test the four size pairs at initialization in a private copy of the unmodified trace build.
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd -P)/update_tlou.sh"

prepare_probe() {
    local draw=runtime/modules/libSceGnmDriver/ps4_gnm_draw inputs obj
    [ "$(pwd -P)" = "$1" ] && [ "$1" != "$2" ] || fail "Expected separate copy"
    require_regular code_126.s
    require_regular "$draw.mm"
    grep -Fxq 'build code_126.o: compile_s code_126.s' build.ninja || fail "Unknown assembly rule"
    grep -Fxq "build $draw.o: compile_mm $draw.mm" build.ninja || fail "Unknown draw rule"
    inputs="$(link_inputs build.ninja)"
    for obj in code_126.o "$draw.o"; do
        grep -Fxq "$obj" <<< "$inputs" || fail "Missing link input $obj"
    done
    perl - code_126.s "$draw.mm" <<'PERL'
use strict;
use warnings;
sub readfile {
    open my $f,'<',$_[0] or die $!;
    local $/;
    return scalar <$f>;
}
my ($asm,$draw) = map { readfile($_) } @ARGV;
# Match only the observed initializer in this retained build. Verify all eight
# immediate loads before writing either file. Do not change the aspect ratios.
my $label = "_fn_0x910b00:\n";
my $start = index($asm,$label);
die "Missing or duplicate initializer\n" unless $start >= 0 && $start == rindex($asm,$label);
my $body = substr($asm,$start);
$body =~ s/\n(?:\.globl |_fn_0x).*//s;
die "Unexpected settings base\n" unless $body =~ m{// 0x910b00: LEA RCX, \[RIP\+0xf09f09\]};
my $oldlen = length $body;
for my $offset (qw(8 c 18 1c 24 28 38 3c)) {
    my ($old,$new) = $offset =~ /^(8|18|24|38)$/ ? ('780','3c0') : ('438','21c');
    my $marker = "MOV [RCX+0x$offset], 0x$old";
    my $n = ($body =~ s{(// 0x910b[0-9a-f]{2}: \Q$marker\E[ \t]*\n[ \t]+movz?[ \t]+w17,[ \t]*#)0x$old(?=[ \t]*(?:, *lsl #0)?[ \t]*(?:\n|\z))}{$1 . "0x$new"}ge);
    die "Unexpected instruction at settings +0x$offset. Stopping before relink.\n" unless $n == 1;
}
substr($asm,$start,$oldlen) = $body;
print "Verified and changed four size pairs in fn_0x910b00\n";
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
    TARGETS=(code_126.o "$draw.o")
}
src="$HOME/Downloads/TLOU_720p_Trace"
dst="$HOME/Downloads/TLOU_540p_Init"
case "${1:-}" in
build)
    require_regular "$src/.caller-trace"
    ( TLOU_TEST_COPY=1 main "$src" "$dst" )
    touch "$dst/.init-test"
    echo "Use bash init_540p.sh run for this copy."
    ;;
run)
    require_regular "$dst/.init-test"
    cd "$dst/eboot.app/Contents/MacOS"
    unset PS4_NEO_MODE
    # Keep the previous display response fixed so the change is confined to the game's initializer.
    export PS4_PRO=0 PS4_UPSCALE=off TLOU_PROBE=720 TLOU_TRACE_CALLERS=1
    export PS4RECOMP_DATA_DIR="$dst/size-data" PS4_SAVEDATA_DIR="$dst/size-data/saves"
    mkdir -p "$PS4_SAVEDATA_DIR"
    log="$(mktemp "$dst/scene.XXXXXX")"
    echo "Scene log $log"
    export PS4_PAD_CTL="$dst/trace-control.txt"
    touch "$PS4_PAD_CTL"
    ./eboot 2>&1 | awk '/\[gnm-trace\].*(rt0=yes|dispatch CS=|CS img|PS img)|\[tlou-trace\].*return=|\[tlou-probe\]|\[videoout\] RegisterBuffers|[Ee]rror|[Ff]atal/ {print; fflush()}' | tee "$log"
    ;;
*) fail "Use build or run";;
esac
