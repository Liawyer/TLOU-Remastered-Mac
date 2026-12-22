#!/usr/bin/perl
# SPDX-License-Identifier: GPL-2.0-or-later
# Read-only candidate search. Recompiled guest comments, not host instruction offsets.
use strict;
use warnings;
my $dir = shift // "$ENV{HOME}/Downloads/TLOU_720p_Trace";
chdir $dir or die "Cannot open $dir: $!\n";
my @files = sort glob('code_*.s');
die "No retained assembly in $dir\n" unless @files;
my ($base,$hits,$pairs,$verified) = (0x181aa10,0,0,0);
print "Guest size candidates. Addresses and literals are clues, not verified writers.\n";
for my $file (@files) {
    open my $fh,'<',$file or die "$file: $!\n";
    my ($fn,$pending,$context,$reg,$remain,$prior) = ('?',undef,'','',0,undef);
    while (<$fh>) {
        if (/^_fn_0x([a-fA-F0-9]+):/) {
            ($fn,$pending,$remain,$prior) = ($1,undef,0,undef);
            next;
        }
        next unless index($_,'// 0x') >= 0;
        next unless m{// 0x([a-fA-F0-9]+): (.+)};
        my ($pc,$op)=(hex($1),$2);
        if ($pending) {
            my ($addr,$delta,$line,$ins)=@$pending;
            my $dest=($pc+$delta) & 0xffffffff;
            if ($pc>$addr && $pc-$addr<=15 && $dest>=$base && $dest<=$base+0x60) {
                $verified=1 if $addr==0x8e4384 && $dest==$base;
                $hits++;
                $context=sprintf "%s:%d fn=%s 0x%x -> settings+0x%x",$file,$line,$fn,$addr,$dest-$base;
                print "$context $ins\n";
                if ($ins =~ /^LEA (\w+),/ && $dest==$base) {
                    $reg=$1; $remain=40;
                }
            }
            $pending=undef;
        }
        if ($op =~ /\[RIP([+-])0x([a-fA-F0-9]+)\]/) {
            $pending=[$pc,($1 eq '-' ? -1 : 1)*hex($2),$.,$op];
        }
        if ($remain>0) {
            $remain--;
            printf "  %d 0x%x %s\n",$.,$pc,$op if $op =~ /\[\Q$reg\E\+0x(?:1c|20|24|28|2c|30|34|38)\]/i;
            $remain=0 if $op =~ /^(?:MOV|LEA|POP|XOR) \Q$reg\E(?:,|$)/;
        }
        next unless $op =~ /0x/;
        if ($op =~ /0x0*(?:43800000780|78000000438|4487000044f00000|44f0000044870000)\b/i) {
            print "Packed candidate $file:$. fn=$fn $op\n";
            $pairs++;
        }
        next unless $op =~ /(?:, | )0x0*(780|438|44f00000|44870000)\b/i;
        my $kind = lc($1) =~ /^(780|44f00000)$/ ? 'W' : 'H';
        if ($prior && $prior->[0] ne $kind && $pc>$prior->[1] && $pc-$prior->[1]<=160) {
            print "Pair $file:$prior->[2],$. fn=$fn $prior->[3] / $op\n";
            $pairs++;
        }
        $prior=[$kind,$pc,$.,$op];
    }
    close $fh;
}
print "Files ",scalar(@files)," refs $hits candidate pairs $pairs known load ",($verified?'verified':'MISSING'),"\n";
