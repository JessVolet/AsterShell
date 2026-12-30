package helpers

import "testing"

func TestRemovableOperationsProtectSystemMounts(t *testing.T) {
	devices := []blockDevice{
		{Name: "/dev/sda1", Mounts: []string{"/", "/home"}},
		{Name: "/dev/sdb1", Mounts: []string{"/run/media/user/games"}},
		{Name: "/dev/sdc1"},
		{Name: "/dev/sdd1", Mounts: []string{"/media/user/../../boot"}},
	}
	for _, tc := range []struct {
		op, name string
		allowed  bool
	}{
		{"unmount", "/dev/sda1", false}, {"unmount", "/dev/sdb1", true},
		{"mount", "/dev/sdc1", true}, {"mount", "/dev/sdb1", false},
		{"unmount", "/dev/sdd1", false}, {"mount", "/dev/unknown", false},
	} {
		if got := removableAllowed(devices, tc.op, tc.name); got != tc.allowed {
			t.Errorf("%s %s: got %v", tc.op, tc.name, got)
		}
	}
}
