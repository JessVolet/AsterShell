package helpers

import (
	"encoding/binary"
	"testing"
)

func TestPulseAnalyzer(t *testing.T) {
	var a pulseAnalyzer
	buf := make([]byte, pulseWindow*2)
	for i := 0; i < silentWindows; i++ {
		if s := a.sample(buf); s.RMS != 0 || s.State != "active" {
			t.Fatalf("silent sample: %+v", s)
		}
	}
	if a.silent != silentWindows {
		t.Fatal("silence not detected")
	}
	for i := 0; i < len(buf); i += 2 {
		binary.LittleEndian.PutUint16(buf[i:], 16384)
	}
	if s := a.sample(buf); s.RMS != 1 || a.silent != 0 {
		t.Fatalf("loud sample: %+v", s)
	}
	clear(buf)
	if s := a.sample(buf); s.RMS <= 0 || s.RMS >= 1 {
		t.Fatalf("release envelope: %+v", s)
	}
}

func TestPulseSinkName(t *testing.T) {
	out := []byte("id 42, type PipeWire:Interface:Node\n  * node.name = \"alsa_output.test\"\n")
	m := sinkName.FindSubmatch(out)
	if len(m) != 2 || string(m[1]) != "alsa_output.test" {
		t.Fatalf("sink name: %q", m)
	}
}
