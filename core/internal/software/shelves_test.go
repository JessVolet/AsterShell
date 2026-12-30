package software

import (
	"context"
	"strings"
	"testing"
)

func TestShelfComponentsUseLocalDesktopMetadata(t *testing.T) {
	xml := `<components>
      <component type="desktop-application"><id>org.example.Emulator</id>
        <name>Emulator</name><name xml:lang="es">Emulador</name>
        <categories><category>Game</category><category>Emulator</category></categories>
      </component>
      <component type="runtime"><id>org.example.Runtime</id><name>Runtime</name>
        <categories><category>Game</category></categories>
      </component>
      <component type="desktop-application"><id>invalid</id><name>Invalid</name></component>
    </components>`
	items, err := readShelfComponents(context.Background(), strings.NewReader(xml), "flathub", "user")
	if err != nil || len(items) != 1 {
		t.Fatalf("items: %+v, error: %v", items, err)
	}
	if p := items[0].pkg; p.Name != "Emulator" || p.Remote != "flathub" || p.Installation != "user" {
		t.Fatalf("unexpected package: %+v", p)
	}
	if len(items[0].categories) != 2 {
		t.Fatal("missing categories")
	}
}

func TestShelfRejectsUnknownCategoryWithoutProvider(t *testing.T) {
	s, err := New(t.TempDir(), func(context.Context, string, ...string) ([]byte, error) {
		t.Fatal("shelf must not start a provider")
		return nil, nil
	})
	if err != nil {
		t.Fatal(err)
	}
	if _, err := s.Catalog(context.Background(), "shelf", "invalid"); err == nil {
		t.Fatal("expected invalid category")
	}
}
