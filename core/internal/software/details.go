package software

import (
	"context"
	"encoding/xml"
	"errors"
	"io"
	"net/url"
	"os"
	"path/filepath"
	"runtime"
	"strings"
)

// Details is optional metadata from the locally cached Flatpak AppStream catalog.
type Details struct {
	Summary     string   `json:"summary"`
	Description string   `json:"description"`
	Screenshots []string `json:"screenshots"`
}

// Permissions reads the cached Flatpak manifest without changing the installation.
func (s *Service) Permissions(ctx context.Context, id, remote, scope string) ([]string, error) {
	if !appID.MatchString(id) || !remoteID.MatchString(remote) {
		return nil, errors.New("Identificador de aplicación o remoto inválido.")
	}
	var data []byte
	var err error
	if scope == "user" || scope == "system" {
		data, err = s.run(ctx, "flatpak", "info", "--"+scope, "--show-permissions", id)
	} else {
		for _, candidate := range []string{"user", "system"} {
			data, err = s.run(ctx, "flatpak", "remote-info", "--"+candidate, "--cached", "--show-metadata", remote, id)
			if err == nil || ctx.Err() != nil {
				break
			}
		}
	}
	if err != nil {
		return nil, err
	}
	return permissionLines(string(data)), nil
}

func permissionLines(metadata string) []string {
	section := ""
	lines := []string{}
	for _, line := range strings.Split(metadata, "\n") {
		line = strings.TrimSpace(line)
		if strings.HasPrefix(line, "[") && strings.HasSuffix(line, "]") {
			section = line
			continue
		}
		if section != "[Context]" && section != "[Session Bus Policy]" && section != "[System Bus Policy]" {
			continue
		}
		if strings.Contains(line, "=") && len(line) <= 4096 && len(lines) < 40 {
			lines = append(lines, strings.TrimSuffix(line, ";"))
		}
	}
	return lines
}

type localizedText struct {
	Lang string `xml:"http://www.w3.org/XML/1998/namespace lang,attr"`
	Text string `xml:",chardata"`
}
type componentDetails struct {
	ID          string          `xml:"id"`
	Summary     []localizedText `xml:"summary"`
	Description []struct {
		Lang  string `xml:"http://www.w3.org/XML/1998/namespace lang,attr"`
		Inner string `xml:",innerxml"`
	} `xml:"description"`
	Screenshots []struct {
		Images []struct {
			Type string `xml:"type,attr"`
			URL  string `xml:",chardata"`
		} `xml:"image"`
	} `xml:"screenshots>screenshot"`
}

// AppStream descriptions contain a restricted XML markup vocabulary.
func descriptionText(raw string) string {
	dec := xml.NewDecoder(strings.NewReader("<root>" + raw + "</root>"))
	var out strings.Builder
	for {
		token, err := dec.Token()
		if err != nil {
			break
		}
		switch t := token.(type) {
		case xml.CharData:
			out.Write(t)
		case xml.EndElement:
			if t.Name.Local == "p" || t.Name.Local == "li" {
				out.WriteString("\n")
			}
		}
		if out.Len() > 16000 {
			break
		}
	}
	return strings.TrimSpace(out.String())
}

func readDetails(ctx context.Context, reader io.Reader, id string) (Details, error) {
	dec := xml.NewDecoder(io.LimitReader(reader, 128<<20))
	for {
		if err := ctx.Err(); err != nil {
			return Details{}, err
		}
		token, err := dec.Token()
		if err == io.EOF {
			return Details{}, errors.New("Metadatos no disponibles en la caché local.")
		}
		if err != nil {
			return Details{}, err
		}
		start, ok := token.(xml.StartElement)
		if !ok || start.Name.Local != "component" {
			continue
		}
		var c componentDetails
		if err := dec.DecodeElement(&c, &start); err != nil {
			return Details{}, err
		}
		if c.ID != id {
			continue
		}
		d := Details{Screenshots: []string{}}
		for _, s := range c.Summary {
			if s.Lang == "" {
				d.Summary = strings.TrimSpace(s.Text)
				break
			}
		}
		for _, s := range c.Description {
			if s.Lang == "" {
				d.Description = descriptionText(s.Inner)
				break
			}
		}
		for _, shot := range c.Screenshots {
			for _, image := range shot.Images {
				if image.Type != "source" && image.Type != "" {
					continue
				}
				raw := strings.TrimSpace(image.URL)
				u, err := url.Parse(raw)
				if err == nil && u.Scheme == "https" && u.Host != "" && u.User == nil {
					d.Screenshots = append(d.Screenshots, raw)
					break
				}
			}
			if len(d.Screenshots) >= 12 {
				break
			}
		}
		return d, nil
	}
}

// Details reads only known local Flatpak cache paths. It never runs commands or
// retrieves metadata from a URL supplied by the caller.
func appStreamRoots() (string, []string) {
	arch := map[string]string{"amd64": "x86_64", "arm64": "aarch64", "386": "i386", "arm": "arm"}[runtime.GOARCH]
	if arch == "" {
		return "", nil
	}
	userData := os.Getenv("XDG_DATA_HOME")
	if userData == "" {
		home, err := os.UserHomeDir()
		if err != nil {
			return "", nil
		}
		userData = filepath.Join(home, ".local", "share")
	}
	return arch, []string{filepath.Join(userData, "flatpak"), "/var/lib/flatpak"}
}

// Attach cached icons when available, including for uninstalled applications.
func (s *Service) AttachIcons(items []Package) {
	arch, roots := appStreamRoots()
	for i := range items {
		p := &items[i]
		if !appID.MatchString(p.ID) || !remoteID.MatchString(p.Remote) {
			continue
		}
		for _, root := range roots {
			path := filepath.Join(root, "appstream", p.Remote, arch, "active", "icons", "64x64", p.ID+".png")
			if info, err := os.Stat(path); err == nil && info.Mode().IsRegular() {
				p.Icon = (&url.URL{Scheme: "file", Path: path}).String()
				break
			}
		}
	}
}

func (s *Service) Details(ctx context.Context, id, remote string) (Details, error) {
	if !appID.MatchString(id) || !remoteID.MatchString(remote) {
		return Details{}, errors.New("Identificador de aplicación o remoto inválido.")
	}
	arch, roots := appStreamRoots()
	if arch == "" {
		return Details{}, errors.New("Arquitectura no compatible.")
	}
	for _, root := range roots {
		path := filepath.Join(root, "appstream", remote, arch, "active", "appstream.xml")
		file, err := os.Open(path)
		if err != nil {
			continue
		}
		d, err := readDetails(ctx, file, id)
		file.Close()
		if err == nil {
			return d, nil
		}
		if ctx.Err() != nil {
			return Details{}, ctx.Err()
		}
	}
	return Details{}, errors.New("Metadatos no disponibles en la caché local.")
}
