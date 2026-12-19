// SPDX-License-Identifier: GPL-2.0-or-later
#include "ps4_pad_mouse.h"
#include "ps4_pad_map.h"
#include <assert.h>
#include <math.h>
#include <stdio.h>
#include <string.h>

typedef struct { uint32_t buttons; uint8_t l2, r2, rx, ry; } Report;

static Report read_mouse(Ps4PadMouse *m, uint64_t now, Report base) {
    ps4_pad_mouse_merge(m, now, &base.buttons, &base.l2, &base.r2, &base.rx, &base.ry);
    return base;
}

static Report neutral(void) { return (Report){.rx = 128, .ry = 128}; }

static void motion(void) {
    Ps4PadMouse m;
    ps4_pad_mouse_reset(&m, true, 0);
    ps4_pad_mouse_motion(&m, .25, -.25, 4000);
    ps4_pad_mouse_motion(&m, .25, -.25, 7000);
    Report r = read_mouse(&m, 8000, neutral());
    assert(r.rx > 128 && r.ry < 128);
    Report repeat = read_mouse(&m, 9000, neutral());
    assert(repeat.rx == r.rx && repeat.ry == r.ry);
    r = read_mouse(&m, 16000, neutral());
    assert(r.rx == 128 && r.ry == 128);

    ps4_pad_mouse_motion(&m, -100, 0, 20000);
    r = read_mouse(&m, 24000, neutral());
    assert(r.rx == 0 && r.ry == 128);
    ps4_pad_mouse_motion(&m, 0, 100, 29000);
    r = read_mouse(&m, 32000, neutral());
    assert(r.rx == 128 && r.ry == 255);
    ps4_pad_mouse_motion(&m, 100, 100, 39000);
    r = read_mouse(&m, 40000, neutral());
    assert(r.rx == r.ry && r.rx > 128 && r.rx < 255);
    ps4_pad_mouse_motion(&m, 2, 0, 41000);
    ps4_pad_mouse_motion(&m, -2, 0, 42000);
    r = read_mouse(&m, 48000, neutral());
    assert(r.rx == 128 && r.ry == 128);
}

static void timing(void) {
    // Equal motion velocity at 60 and 30 reads/s gives equal stick deflection.
    Ps4PadMouse m;
    ps4_pad_mouse_reset(&m, true, 0);
    ps4_pad_mouse_motion(&m, 3.0, 0, 16000);
    Report a = read_mouse(&m, 16667, neutral());
    ps4_pad_mouse_reset(&m, true, 0);
    ps4_pad_mouse_motion(&m, 3.0, 0, 16000);
    ps4_pad_mouse_motion(&m, 3.0, 0, 32000);
    Report b = read_mouse(&m, 33334, neutral());
    assert(a.rx == b.rx && a.rx > 128 && a.rx < 255);
    ps4_pad_mouse_motion(&m, 100, 0, 40000);
    assert(read_mouse(&m, 200000, neutral()).rx == 128); // discard stale motion
    ps4_pad_mouse_motion(&m, NAN, INFINITY, 201000);
    assert(read_mouse(&m, 208000, neutral()).rx == 128);
}

static void buttons(void) {
    Ps4PadMouse m;
    ps4_pad_mouse_reset(&m, true, 0);
    const Report key = {.buttons = PS4_PADMAP_L2 | PS4_PADMAP_CROSS, .l2 = 255,
                        .rx = 128, .ry = 128};
    ps4_pad_mouse_button(&m, true, true);
    ps4_pad_mouse_button(&m, false, true);
    Report r = read_mouse(&m, 0, key);
    assert(r.buttons == (key.buttons | PS4_PADMAP_R2) && r.r2 == 255 && r.l2 == 255);
    ps4_pad_mouse_button(&m, false, false);
    r = read_mouse(&m, 1000, key);
    assert(r.l2 == 255 && r.buttons == (key.buttons | PS4_PADMAP_R2));
    // Releasing the keyboard trigger cannot release a mouse-held trigger.
    r = read_mouse(&m, 2000, neutral());
    assert(r.buttons == PS4_PADMAP_R2 && r.r2 == 255 && r.l2 == 0);
    ps4_pad_mouse_button(&m, true, false);
    r = read_mouse(&m, 3000, neutral());
    assert(r.buttons == 0 && r.r2 == 0);
    // A quick click between reads appears once.
    ps4_pad_mouse_button(&m, false, true);
    ps4_pad_mouse_button(&m, false, false);
    r = read_mouse(&m, 4000, neutral());
    assert(r.buttons == PS4_PADMAP_L2 && r.l2 == 255);
    r = read_mouse(&m, 5000, neutral());
    assert(r.buttons == 0 && r.l2 == 0);
}

static void capture(void) {
    Ps4PadMouse m = {0}; // disabled by default
    const Report pad = {.buttons = PS4_PADMAP_R1, .l2 = 45, .rx = 200, .ry = 100};
    ps4_pad_mouse_motion(&m, 40, 30, 0);
    ps4_pad_mouse_button(&m, true, true);
    Report r = read_mouse(&m, 8000, pad);
    assert(r.buttons == pad.buttons && r.l2 == pad.l2 && r.rx == pad.rx && r.ry == pad.ry);
    ps4_pad_mouse_reset(&m, true, 8000);
    ps4_pad_mouse_motion(&m, 100, 0, 9000);
    ps4_pad_mouse_button(&m, true, true);
    r = read_mouse(&m, 16000, pad);
    assert(r.rx == 255 && r.ry == 128 && r.r2 == 255 && r.l2 == pad.l2);
    // Focus loss cancels held buttons, short clicks, pending deltas, and sampled movement.
    ps4_pad_mouse_motion(&m, 20, 10, 16500);
    ps4_pad_mouse_button(&m, false, true);
    ps4_pad_mouse_reset(&m, false, 17000);
    r = read_mouse(&m, 18000, neutral());
    assert(r.rx == 128 && r.ry == 128 && r.buttons == 0 && r.l2 == 0 && r.r2 == 0);
    ps4_pad_mouse_reset(&m, true, 19000);
    r = read_mouse(&m, 27000, pad);
    assert(r.rx == pad.rx && r.ry == pad.ry && r.buttons == pad.buttons && r.l2 == pad.l2);
}

int main(int argc, char **argv) {
    if (argc != 2) return 2;
    if (!strcmp(argv[1], "motion")) motion();
    else if (!strcmp(argv[1], "timing")) timing();
    else if (!strcmp(argv[1], "buttons")) buttons();
    else if (!strcmp(argv[1], "capture")) capture();
    else return 2;
    printf("PASS %s\n", argv[1]);
    return 0;
}
