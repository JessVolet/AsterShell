package helpers

import (
	"context"
	"encoding/binary"
	"fmt"
	"io"
	"math"
	"os/exec"
	"regexp"
	"syscall"
	"time"

	"golang.org/x/sys/unix"
)

// Pulse analysis runs only in the short-lived helper. PCM is never stored or
// sent to the UI. One 1000-sample window at 24 kHz produces 24 updates/s.
const pulseWindow = 1000
const silentWindows = 36

type pulseAnalyzer struct {
	envelope float64
	silent   int
}

type pulseSample struct {
	RMS   float64 `json:"rms"`
	State string  `json:"state"`
}

func (a *pulseAnalyzer) sample(pcm []byte) pulseSample {
	var sum float64
	for i := 0; i+1 < len(pcm); i += 2 {
		v := float64(int16(binary.LittleEndian.Uint16(pcm[i:]))) / 32768
		sum += v * v
	}
	if len(pcm) < 2 {
		return pulseSample{State: "silent"}
	}
	rms := math.Sqrt(sum / float64(len(pcm)/2))
	if rms < 0.001 {
		a.silent++
	} else {
		a.silent = 0
	}
	// Normalize quiet listening levels while bounding the visual signal.
	target := math.Min(1, rms*5)
	if target > a.envelope {
		a.envelope = target
	} else {
		a.envelope += (target - a.envelope) * 0.22
	}
	return pulseSample{RMS: a.envelope, State: "active"}
}

var sinkName = regexp.MustCompile(`(?m)^\s*\*?\s*node\.name\s*=\s*"([^"\r\n]+)"`)

func defaultPulseSink(ctx context.Context) (string, error) {
	out, err := exec.CommandContext(ctx, "wpctl", "inspect", "@DEFAULT_AUDIO_SINK@").Output()
	if err != nil {
		return "", fmt.Errorf("salida PipeWire no disponible")
	}
	match := sinkName.FindSubmatch(out)
	if len(match) != 2 {
		return "", fmt.Errorf("salida PipeWire sin nombre")
	}
	return string(match[1]), nil
}

func audioPulse() error {
	ctx, cancel := context.WithTimeout(context.Background(), 3*time.Second)
	sink, err := defaultPulseSink(ctx)
	cancel()
	if err != nil {
		_ = output(pulseSample{State: "unavailable"})
		return nil
	}
	// Explicitly target the sink monitor. Never fall back to a microphone.
	cmd := exec.Command("pw-record", "--raw", "--rate", "24000", "--channels", "1",
		"--format", "s16", "--target", sink, "--properties",
		`{"stream.capture.sink":true,"node.dont-fallback":true,"node.name":"aster-audio-pulse"}`, "-")
	cmd.SysProcAttr = &syscall.SysProcAttr{Pdeathsig: unix.SIGTERM}
	cmd.Stderr = io.Discard
	stream, err := cmd.StdoutPipe()
	if err != nil || cmd.Start() != nil {
		_ = output(pulseSample{State: "unavailable"})
		return nil
	}
	defer func() {
		_ = cmd.Process.Kill()
		_ = cmd.Wait()
	}()
	// A disconnected or suspended sink may leave the pipe open without data.
	watchdog := time.AfterFunc(3*time.Second, func() { _ = cmd.Process.Kill() })
	defer watchdog.Stop()
	var analyzer pulseAnalyzer
	buf := make([]byte, pulseWindow*2)
	for {
		if _, err := io.ReadFull(stream, buf); err != nil {
			_ = output(pulseSample{State: "unavailable"})
			return nil
		}
		watchdog.Reset(3 * time.Second)
		sample := analyzer.sample(buf)
		if analyzer.silent >= silentWindows {
			_ = output(pulseSample{State: "silent"})
			return nil
		}
		if err := output(sample); err != nil {
			return err
		}
	}
}
