package software

import (
	"context"
	"errors"
	"os"
	"reflect"
	"strings"
	"testing"
)

func TestPermissions(t *testing.T) {
	var calls [][]string
	s := &Service{run: func(_ context.Context, name string, args ...string) ([]byte, error) {
		calls = append(calls, append([]string{name}, args...))
		if len(calls) == 1 {
			return nil, errors.New("not in user remote")
		}
		return []byte("[Application]\nname=org.example.App\n[Context]\nsockets=wayland;x11;\nfilesystems=home;\n[Session Bus Policy]\norg.example.Service=talk\n"), nil
	}}
	lines, err := s.Permissions(context.Background(), "org.example.App", "flathub", "")
	if err != nil || !reflect.DeepEqual(lines, []string{"sockets=wayland;x11", "filesystems=home", "org.example.Service=talk"}) {
		t.Fatalf("permissions = %v, %v", lines, err)
	}
	if len(calls) != 2 || calls[1][2] != "--system" {
		t.Fatalf("calls = %v", calls)
	}
	if _, err := s.Permissions(context.Background(), "../../bad", "flathub", "user"); err == nil {
		t.Fatal("accepted invalid app ID")
	}
}

// Opt-in check against the host's existing Flatpak cache.
func TestLocalAppStream(t *testing.T) {
	if os.Getenv("ASTER_TEST_LOCAL_APPSTREAM") != "1" {
		t.Skip("local Flatpak cache check is opt-in")
	}
	d, err := (&Service{}).Details(context.Background(), "org.libretro.RetroArch", "flathub")
	if err != nil || d.Summary == "" || len(d.Screenshots) == 0 {
		t.Fatalf("local metadata = %+v, error = %v", d, err)
	}
}

func TestReadDetails(t *testing.T) {
	data := `<components>
    <component><id>org.example.Other</id></component>
    <component><id>org.example.App</id>
      <summary xml:lang="es">Resumen</summary><summary>Summary</summary>
      <description><p>Hello <em>world</em>.</p><ul><li>One</li><li>Two</li></ul></description>
      <screenshots>
        <screenshot><image type="thumbnail">https://example.org/thumb</image><image type="source">https://example.org/full.png</image></screenshot>
        <screenshot><image type="source">file:///etc/passwd</image></screenshot>
        <screenshot><image type="source">http://example.org/no.png</image></screenshot>
      </screenshots>
    </component></components>`
	d, err := readDetails(context.Background(), strings.NewReader(data), "org.example.App")
	if err != nil || d.Summary != "Summary" || !strings.Contains(d.Description, "Hello world.") ||
		len(d.Screenshots) != 1 || d.Screenshots[0] != "https://example.org/full.png" {
		t.Fatalf("details = %+v, error = %v", d, err)
	}
}
func TestDetailsRejectsInvalidInputAndCancellation(t *testing.T) {
	s := &Service{}
	if _, err := s.Details(context.Background(), "org.example.App", "../../etc"); err == nil {
		t.Fatal("accepted invalid remote")
	}
	ctx, cancel := context.WithCancel(context.Background())
	cancel()
	if _, err := readDetails(ctx, strings.NewReader("<components/>"), "org.example.App"); err == nil {
		t.Fatal("ignored cancellation")
	}
}
