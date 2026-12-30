package helpers

import "testing"

func TestDecodePaletteMatugenFormats(t *testing.T) {
	for _, input := range []string{
		`{"colors":{"primary":{"default":"#123456"},"surface":{"default":"#abcdef"}}}`,
		`{"colors":{"primary":{"default":{"color":"#123456"}},"surface":{"default":{"color":"#abcdef"}}}}`,
	} {
		roles, err := decodePalette([]byte(input))
		if err != nil || roles["primary"] != "#123456" || roles["surface"] != "#abcdef" {
			t.Fatalf("roles=%v err=%v", roles, err)
		}
	}
	if _, err := decodePalette([]byte(`{"colors":{}}`)); err == nil {
		t.Fatal("expected incomplete palette error")
	}
}
