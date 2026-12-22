#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Reuse the working Phase 5 scene sizes. This only rebuilds the video module.
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd -P)/update_tlou.sh"

prepare_probe() {
    local v=runtime/modules/libSceVideodec/ps4_videodec inputs
    [ "$(pwd -P)" = "$1" ] && [ "$1" != "$2" ] || fail "Expected isolated copy"
    require_regular "$v.c"
    grep -Fxq "build $v.o: compile_c $v.c" build.ninja || fail "Unknown decoder rule"
    inputs="$(link_inputs build.ninja)"
    grep -Fxq "$v.o" <<< "$inputs" || fail "Missing decoder link input"
    perl - "$v.c" <<'PERL'
use strict;
use warnings;
my $path=shift;
open my $in,'<',$path or die $!;
local $/;
my $s=<$in>;
close $in;
my $helper=<<'C';
// Only for the TLOU 540p build. Box-filter NV12 in place, averaging U and V
// independently. The narrower output trails reads. Each plane's first row
// consumes both source pixels before overwriting the first.
static void tlou_half_plane(uint8_t *out, const uint8_t *in, unsigned rows,
                            unsigned channels, unsigned stride) {
    for (unsigned y=0; y<rows; ++y) {
        const uint8_t *a=in+y*3840u, *b=a+1920;
        uint8_t *dst=out+y*stride;
        for (unsigned x=0; x<960; x+=channels) {
            for (unsigned k=0; k<channels; ++k) {
                unsigned j=x*2+k;
                dst[x+k]=(uint8_t)((a[j]+a[j+channels]+b[j]+b[j+channels]+2u)/4u);
            }
        }
        memset(dst+960,channels==1 ? 16 : 128,stride-960);
    }
}
static void tlou_pack_video(uint8_t *data, unsigned stride) {
    tlou_half_plane(data,data,540,1,stride);
    tlou_half_plane(data+0x87000u,data+1920u*1088u,270,2,stride);
}
C
my $at='static int32_t vdec_emit(';
my $copy='    h264vt_copy_nv12(f, ctx->mem_base + fb->pFrameBuffer);';
my $patch=<<'C';
    // Keep the original decoder metadata and buffer capacity. Only change
    // the pixel layout consumed by this title's fixed video compute pass.
    const char *layout=getenv("TLOU_VIDEO_STRIDE");
    if (layout && w==1920 && h==1080 && pitch==1920 && ah==1088 &&
        need==3133440 && (!strcmp(layout,"1024") || !strcmp(layout,"960"))) {
        unsigned stride=!strcmp(layout,"960") ? 960u : 1024u;
        tlou_pack_video(ctx->mem_base + fb->pFrameBuffer,stride);
        static unsigned reports;
        if (__atomic_fetch_add(&reports,1u,__ATOMIC_RELAXED)<4)
            fprintf(stderr,"[tlou-video] 1920x1080 -> 960x540 stride=%u Y=0x%llx UV=0x%llx\n",
                    stride,(unsigned long long)fb->pFrameBuffer,
                    (unsigned long long)fb->pFrameBuffer+0x87000ull);
    }
C
for my $m ($at,$copy) {
    die "Unsupported decoder source\n" unless index($s,$m)>=0 && index($s,$m)==rindex($s,$m);
}
die "Already modified\n" if $s =~ /tlou_pack_video/;
substr($s,index($s,$copy)+length($copy),0)="\n".$patch;
substr($s,index($s,$at),0)=$helper;
open my $out,'>',$path or die $!;
print $out $s or die $!;
close $out or die $!;
PERL
    TARGETS=("$v.o")
}
src="$HOME/Downloads/TLOU_540p_Init"
dst="$HOME/Downloads/TLOU_540p_Video"
case "${1:-}" in
build)
    require_regular "$src/.init-test"
    ( TLOU_TEST_COPY=1 main "$src" "$dst" )
    touch "$dst/.video-test"
    echo "Use bash video_540p.sh run for this experiment."
    ;;
run|tight|control)
    require_regular "$dst/.video-test"
    cd "$dst/eboot.app/Contents/MacOS"
    unset PS4_NEO_MODE PS4_VIDEODEC_DUMP TLOU_VIDEO_STRIDE TLOU_TRACE_CALLERS
    export PS4_PRO=0 PS4_UPSCALE=off TLOU_PROBE=720
    export PS4RECOMP_DATA_DIR="$dst/video-data" PS4_SAVEDATA_DIR="$dst/video-data/saves"
    mkdir -p "$PS4_SAVEDATA_DIR"
    case "$1" in
        run) export TLOU_VIDEO_STRIDE=1024;;
        tight) export TLOU_VIDEO_STRIDE=960;;
    esac
    log="$(mktemp "$dst/video-$1.XXXXXX")"
    echo "Log $log"
    ./eboot 2>&1 | awk '/\[tlou-video\]|libSceVideodec|RegisterBuffers|[Ff]atal|[Ee]rror/ { print; fflush() }' | tee "$log"
    ;;
*) fail "Usage: bash video_540p.sh build|run|tight|control";;
esac
