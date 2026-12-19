// SPDX-License-Identifier: GPL-2.0-or-later
#include "ps4_pad_mouse.h"
#include "ps4_pad_map.h"
#include <math.h>

// Host mouse units per second, not camera degrees. The game still applies its look curve.
#define SAMPLE_US 8000u
#define MAX_INTERVAL_US 50000u
#define STALE_US 100000u
#define FULL_SPEED 900.0
#define DEADZONE 0.12

void ps4_pad_mouse_reset(Ps4PadMouse *m, bool captured, uint64_t now) {
    *m = (Ps4PadMouse){.captured = captured, .sample_us = now, .rx = 128, .ry = 128};
}

void ps4_pad_mouse_motion(Ps4PadMouse *m, double dx, double dy, uint64_t now) {
    if (!m->captured || !isfinite(dx) || !isfinite(dy) || (dx == 0 && dy == 0)) return;
    if (now < m->motion_us || now - m->motion_us > STALE_US) m->dx = m->dy = 0;
    // Limit extreme reports without losing ordinary fractional motion.
    m->dx = fmax(-1000000.0, fmin(1000000.0, m->dx + dx));
    m->dy = fmax(-1000000.0, fmin(1000000.0, m->dy + dy));
    m->motion_us = now;
}

void ps4_pad_mouse_button(Ps4PadMouse *m, bool primary, bool down) {
    if (!m->captured) return;
    const uint32_t bit = primary ? PS4_PADMAP_R2 : PS4_PADMAP_L2;
    if (down) {
        // Preserve a short click between guest polls, without latching repeated down events.
        if (!(m->held & bit)) m->pressed |= bit;
        m->held |= bit;
    } else {
        m->held &= ~bit;
    }
}

static uint8_t stick_byte(double v) {
    return (uint8_t)lround(128.0 + v * (v < 0 ? 128.0 : 127.0));
}

static void sample(Ps4PadMouse *m, uint64_t now) {
    if (now < m->sample_us) {
        m->sample_us = now;
        m->dx = m->dy = 0;
        m->rx = m->ry = 128;
        return;
    }
    const uint64_t elapsed = now - m->sample_us;
    if (elapsed < SAMPLE_US) return;
    m->sample_us = now;
    m->rx = m->ry = 128;
    const double dx = m->dx, dy = m->dy;
    m->dx = m->dy = 0;
    if (now < m->motion_us || now - m->motion_us > STALE_US) return;
    const double distance = hypot(dx, dy);
    if (distance == 0) return;
    const double seconds = (double)(elapsed > MAX_INTERVAL_US ? MAX_INTERVAL_US : elapsed) / 1e6;
    const double speed = fmin(1.0, distance / (FULL_SPEED * seconds));
    const double radius = DEADZONE + (1.0 - DEADZONE) * speed;
    // Radial clamp preserves direction even when both axes saturate.
    m->rx = stick_byte(dx / distance * radius);
    m->ry = stick_byte(dy / distance * radius);
}

void ps4_pad_mouse_merge(Ps4PadMouse *m, uint64_t now, uint32_t *buttons,
                         uint8_t *l2, uint8_t *r2, uint8_t *rx, uint8_t *ry) {
    if (!m->captured) return;
    const uint32_t mouse_buttons = m->held | m->pressed;
    m->pressed = 0;
    *buttons |= mouse_buttons;
    if (mouse_buttons & PS4_PADMAP_L2) *l2 = 255;
    if (mouse_buttons & PS4_PADMAP_R2) *r2 = 255;
    sample(m, now);
    if (m->rx != 128 || m->ry != 128) {
        *rx = m->rx;
        *ry = m->ry;
    }
}
