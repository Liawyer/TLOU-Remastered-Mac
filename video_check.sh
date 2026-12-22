#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Reuse the Phase 5 binary. Keep the decoder sample local, report only statistics.
set -euo pipefail
base="$HOME/Downloads/TLOU_540p_Init"
[ -f "$base/.init-test" ] || { echo "Missing Phase 5 build"; exit 1; }
cd "$base/eboot.app/Contents/MacOS"
umask 077
work="$(mktemp -d "$base/video-check.XXXXXX")"
report="$(mktemp "$HOME/Desktop/TLOU_Video.XXXXXX")"
mv "$report" "$report.txt"
report="$report.txt"
echo "Report: $report"
export PS4_PAD_CTL="$work/control"
touch "$PS4_PAD_CTL"
export PS4_VIDEODEC_DUMP="$work:60" PS4_VIDEODEC_LOG=1
export PS4_PRO=0 PS4_UPSCALE=off TLOU_PROBE=720
export PS4RECOMP_DATA_DIR="$base/size-data" PS4_SAVEDATA_DIR="$base/size-data/saves"
unset PS4_NEO_MODE PS4_GNM_TRACE PS4_SCREENSHOT_DIR
mkdir -p "$PS4_SAVEDATA_DIR"
cat > "$work/filter.pl" <<'PERL'
use strict;
use warnings;
$|=1;
my ($requests,$draws)=(0,0);
while (<STDIN>) {
    if (/decoder (\d+) picture 60 .*dumped to / && $requests < 4) {
        my $id=$1;
        open my $ctl, '>>', $ENV{PS4_PAD_CTL} or die $!;
        print $ctl "trace\n";
        close $ctl;
        ++$requests;
        print "Requested next GPU frame during decoder $id\n";
    }
    if (/\[gnm-trace\]/) {
        next unless /rt0=|img\[|dispatch CS=|surface copy|surface clear|depth target/;
        ++$draws if /rt0=/;
        print;
    } elsif (/Videodec|h264vt|VideoToolbox|RegisterBuffers|fatal|error|refused/i) {
        s/\Q$ENV{HOME}\E/~/g;
        print;
    }
}
print "Trace requests=$requests traced draws=$draws\n";
PERL
set +e
./eboot 2>&1 | perl "$work/filter.pl" | tee "$report"
status=$?
set -e
perl - "$work" <<'PERL' | tee -a "$report"
use strict;
use warnings;
my $dir=shift;
opendir my $dh,$dir or die $!;
my @files=grep { /^dec\d+_pic60\.nv12$/ } readdir $dh;
print "No decoder sample at picture 60\n" unless @files;
for my $name (@files) {
    open my $fh,'<:raw',"$dir/$name" or die $!;
    local $/;
    my $buf=<$fh>;
    close $fh;
    my ($w,$h,$p)=unpack('vvV',$buf);
    my $ah=16*int(($h+15)/16);
    print "$name width=$w height=$h pitch=$p bytes=",length($buf)-16,"\n";
    if ($w && $h && $p >= $w && length($buf) >= 16+3*$ah*$p/2) {
        for my $plane (0..2) {
            my ($lo,$hi,$sum,$n)=(255,0,0,0);
            for (my $y=0;$y<($plane ? int($h/2) : $h);$y+=4) {
                my $row=16+($y+($plane ? $ah : 0))*$p;
                for (my $x=($plane==2 ? 1 : 0);$x<$w;$x+=8) {
                    my $v=ord(substr($buf,$row+$x,1));
                    $lo=$v if $v<$lo;
                    $hi=$v if $v>$hi;
                    $sum+=$v;
                    ++$n;
                }
            }
            printf "%s min=%d max=%d mean=%.2f\n",substr('YUV',$plane,1),$lo,$hi,$sum/$n if $n;
        }
    } else { print "Unexpected NV12 layout\n"; }
    unlink "$dir/$name" or warn "Local sample cleanup failed: $!";
}
PERL
echo "Report: $report"
exit "$status"
