// Package desktopapps reads installed desktop entries without executing their commands.
package desktopapps

import (
	"bufio"
	"os"
	"path/filepath"
	"regexp"
	"sort"
	"strings"
)

type App struct {
	ID        string `json:"id"`
	Name      string `json:"name"`
	Comment   string `json:"comment"`
	Icon      string `json:"icon"`
	FlatpakID string `json:"flatpakId"`
	Scope     string `json:"scope"`
}

var validID = regexp.MustCompile(`^[A-Za-z0-9][A-Za-z0-9._-]*$`)

func directories() []string {
	home, _ := os.UserHomeDir()
	data := os.Getenv("XDG_DATA_HOME")
	if !filepath.IsAbs(data) {
		data = filepath.Join(home, ".local/share")
	}
	dirs := []string{filepath.Join(data, "applications"), filepath.Join(data, "flatpak/exports/share/applications")}
	system := os.Getenv("XDG_DATA_DIRS")
	if system == "" {
		system = "/usr/local/share:/usr/share"
	}
	for _, dir := range filepath.SplitList(system) {
		if filepath.IsAbs(dir) {
			dirs = append(dirs, filepath.Join(dir, "applications"))
		}
	}
	return append(dirs, "/var/lib/flatpak/exports/share/applications")
}

func readEntry(path string) map[string]string {
	file, err := os.Open(path)
	if err != nil {
		return nil
	}
	defer file.Close()
	values := map[string]string{}
	scanner := bufio.NewScanner(file)
	section := ""
	for scanner.Scan() {
		line := strings.TrimSpace(scanner.Text())
		if strings.HasPrefix(line, "[") {
			section = line
			continue
		}
		if section != "[Desktop Entry]" || strings.HasPrefix(line, "#") {
			continue
		}
		key, value, ok := strings.Cut(line, "=")
		if ok {
			values[strings.TrimSpace(key)] = strings.TrimSpace(value)
		}
	}
	if scanner.Err() != nil {
		return nil
	}
	return values
}

func localized(values map[string]string, key string) string {
	locale := os.Getenv("LC_ALL")
	if locale == "" {
		locale = os.Getenv("LC_MESSAGES")
	}
	if locale == "" {
		locale = os.Getenv("LANG")
	}
	locale = strings.Split(strings.Split(locale, ".")[0], "@")[0]
	for _, lang := range []string{locale, strings.Split(locale, "_")[0]} {
		if lang != "" && values[key+"["+lang+"]"] != "" {
			return values[key+"["+lang+"]"]
		}
	}
	return values[key]
}

// List follows XDG precedence. A hidden user entry masks a system entry with the same ID.
func List() []App {
	seen := map[string]bool{}
	apps := []App{}
	for _, dir := range directories() {
		_ = filepath.WalkDir(dir, func(path string, entry os.DirEntry, err error) error {
			if err != nil || entry.IsDir() || !strings.HasSuffix(entry.Name(), ".desktop") {
				return nil
			}
			rel, err := filepath.Rel(dir, path)
			if err != nil {
				return nil
			}
			id := strings.TrimSuffix(strings.ReplaceAll(rel, string(filepath.Separator), "-"), ".desktop")
			if !validID.MatchString(id) || seen[id] {
				return nil
			}
			values := readEntry(path)
			if values == nil {
				return nil
			}
			seen[id] = true
			if values["Hidden"] == "true" || values["NoDisplay"] == "true" || values["Type"] != "Application" || values["Exec"] == "" && values["DBusActivatable"] != "true" {
				return nil
			}
			name := localized(values, "Name")
			if name == "" {
				return nil
			}
			app := App{ID: id, Name: name, Comment: localized(values, "Comment"), Icon: values["Icon"]}
			if flatpak := values["X-Flatpak"]; validID.MatchString(flatpak) {
				app.FlatpakID = flatpak
				if strings.Contains(path, "/flatpak/exports/share/") {
					app.Scope = "system"
					if strings.HasPrefix(path, filepath.Join(os.Getenv("XDG_DATA_HOME"), "flatpak/exports/share/")) && os.Getenv("XDG_DATA_HOME") != "" {
						app.Scope = "user"
					} else if home, e := os.UserHomeDir(); e == nil && strings.HasPrefix(path, home+string(filepath.Separator)) {
						app.Scope = "user"
					}
				}
			}
			apps = append(apps, app)
			return nil
		})
	}
	sort.SliceStable(apps, func(i, j int) bool { return strings.ToLower(apps[i].Name) < strings.ToLower(apps[j].Name) })
	return apps
}
