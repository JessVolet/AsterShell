package software

import (
	"compress/gzip"
	"context"
	"encoding/xml"
	"io"
	"os"
	"path/filepath"
	"sort"
	"strings"
	"time"
)

type shelfPackage struct {
	pkg        Package
	categories []string
}

type shelfComponent struct {
	Type       string          `xml:"type,attr"`
	ID         string          `xml:"id"`
	Names      []localizedText `xml:"name"`
	Categories []string        `xml:"categories>category"`
}

var shelfCategories = map[string][]string{
	"emulator":    {"Emulator"},
	"browser":     {"WebBrowser"},
	"games":       {"Game"},
	"multimedia":  {"AudioVideo", "Audio", "Video"},
	"tools":       {"Utility", "System"},
	"development": {"Development"},
}

func readShelfComponents(ctx context.Context, reader io.Reader, remote, scope string) ([]shelfPackage, error) {
	dec := xml.NewDecoder(io.LimitReader(reader, 128<<20))
	result := []shelfPackage{}
	for {
		if err := ctx.Err(); err != nil {
			return nil, err
		}
		token, err := dec.Token()
		if err == io.EOF {
			return result, nil
		}
		if err != nil {
			return nil, err
		}
		start, ok := token.(xml.StartElement)
		if !ok || start.Name.Local != "component" {
			continue
		}
		var c shelfComponent
		if err := dec.DecodeElement(&c, &start); err != nil {
			return nil, err
		}
		if (c.Type != "desktop-application" && c.Type != "desktop") || !appID.MatchString(c.ID) || len(c.Categories) == 0 {
			continue
		}
		p := Package{ID: c.ID, Remote: remote, Installation: scope}
		for _, name := range c.Names {
			if name.Lang == "" {
				p.Name = strings.TrimSpace(name.Text)
				break
			}
		}
		if p.Name == "" {
			p.Name = c.ID
		}

		result = append(result, shelfPackage{p, c.Categories})
		if len(result) >= 30000 {
			return result, nil
		}
	}
}

// Local shelves use the AppStream cache already maintained by Flatpak.
// No remote refresh or provider subprocess is started while browsing.
func (s *Service) localShelf(ctx context.Context, query string) ([]Package, error) {
	wanted, ok := shelfCategories[query]
	if !ok {
		return nil, os.ErrInvalid
	}
	s.shelfMu.Lock()
	defer s.shelfMu.Unlock()
	if time.Now().After(s.shelfExpires) {
		arch, roots := appStreamRoots()
		var index []shelfPackage
		seen := map[string]bool{}
		for i, root := range roots {
			paths, _ := filepath.Glob(filepath.Join(root, "appstream", "*", arch, "active", "appstream.xml"))
			legacy, _ := filepath.Glob(filepath.Join(root, "appstream", "*", arch, "appstream.xml.gz"))
			paths = append(paths, legacy...)
			for _, path := range paths {
				rel, err := filepath.Rel(filepath.Join(root, "appstream"), path)
				if err != nil {
					continue
				}
				remote := strings.Split(rel, string(filepath.Separator))[0]
				if !remoteID.MatchString(remote) || seen[remote] {
					continue
				}
				file, err := os.Open(path)
				if err != nil {
					continue
				}
				var reader io.Reader = file
				var compressed *gzip.Reader
				if strings.HasSuffix(path, ".gz") {
					compressed, err = gzip.NewReader(file)
					if err != nil {
						file.Close()
						continue
					}
					reader = compressed
				}
				scope := "user"
				if i != 0 {
					scope = "system"
				}
				packages, err := readShelfComponents(ctx, reader, remote, scope)
				if compressed != nil {
					compressed.Close()
				}
				file.Close()
				if ctx.Err() != nil {
					return nil, ctx.Err()
				}
				if err != nil {
					continue
				}
				seen[remote] = true
				index = append(index, packages...)
			}
		}
		s.shelfIndex = index
		s.shelfExpires = time.Now().Add(5 * time.Minute)
	}
	result := []Package{}
	seen := map[string]bool{}
	for _, entry := range s.shelfIndex {
		if seen[entry.pkg.ID] {
			continue
		}
		match := false
		for _, category := range entry.categories {
			for _, target := range wanted {
				if category == target {
					match = true
				}
			}
		}
		if match {
			result = append(result, entry.pkg)
			seen[entry.pkg.ID] = true
		}
	}
	sort.Slice(result, func(i, j int) bool { return strings.ToLower(result[i].Name) < strings.ToLower(result[j].Name) })
	if len(result) > 8 {
		result = result[:8]
	}
	return result, nil
}
