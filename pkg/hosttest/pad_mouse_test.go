// SPDX-License-Identifier: GPL-2.0-or-later

package hosttest

import "testing"

// TestPadMouse drives the actual portable mouse-to-pad converter with deterministic timestamps.
func TestPadMouse(t *testing.T) {
	bin := buildHostCFlags(t, "pad_mouse", []string{"-lm"}, "../runtime/modules/libScePad/ps4_pad_mouse.c")
	runHostCases(t, bin, []string{"motion", "timing", "buttons", "capture"})
}
