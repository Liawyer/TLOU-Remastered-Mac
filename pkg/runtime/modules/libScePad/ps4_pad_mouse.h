// SPDX-License-Identifier: GPL-2.0-or-later
#ifndef PS4_PAD_MOUSE_H
#define PS4_PAD_MOUSE_H

#include <stdbool.h>
#include <stdint.h>

// Relative mouse -> right stick. Caller owns synchronization and supplies monotonic microseconds.
typedef struct {
    bool captured;
    uint32_t held, pressed;
    double dx, dy;
    uint64_t sample_us, motion_us;
    uint8_t rx, ry;
} Ps4PadMouse;

void ps4_pad_mouse_reset(Ps4PadMouse *m, bool captured, uint64_t now);
void ps4_pad_mouse_motion(Ps4PadMouse *m, double dx, double dy, uint64_t now);
void ps4_pad_mouse_button(Ps4PadMouse *m, bool primary, bool down);
// Merge without clearing keyboard/controller buttons or triggers. Mouse motion takes both
// right-stick axes; at rest other input sources retain their axes.
void ps4_pad_mouse_merge(Ps4PadMouse *m, uint64_t now, uint32_t *buttons,
                         uint8_t *l2, uint8_t *r2, uint8_t *rx, uint8_t *ry);

#endif
