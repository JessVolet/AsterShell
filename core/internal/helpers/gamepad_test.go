package helpers

import "testing"

func TestHatButton(t *testing.T) {
	cases := []struct {
		code uint16
		dir  int32
		want string
	}{
		{0x10, -1, "BTN_DPAD_LEFT"}, {0x10, 1, "BTN_DPAD_RIGHT"},
		{0x11, -1, "BTN_DPAD_UP"}, {0x11, 1, "BTN_DPAD_DOWN"}, {0x10, 0, ""},
	}
	for _, c := range cases {
		if got := hatButton(c.code, c.dir); got != c.want {
			t.Errorf("hatButton(%x, %d) = %q, want %q", c.code, c.dir, got, c.want)
		}
	}
}
