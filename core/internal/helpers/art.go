package helpers

import (
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"image"
	"image/color"
	"image/draw"
	_ "image/gif"
	_ "image/jpeg"
	"image/png"
	"math"
	"math/rand"
	"net/url"
	"os"
	"path/filepath"
	"sort"
	"strconv"
	"strings"
	"time"

	xdraw "golang.org/x/image/draw"
	"golang.org/x/image/math/f64"
	"golang.org/x/image/vector"
	_ "golang.org/x/image/webp"
)

func localPath(s string) (string, error) {
	u, err := url.Parse(s)
	if err != nil {
		return "", err
	}
	if u.Scheme == "file" && (u.Host == "" || u.Host == "localhost") && filepath.IsAbs(u.Path) {
		return u.Path, nil
	}
	if u.Scheme == "" && filepath.IsAbs(s) {
		return s, nil
	}
	return "", fmt.Errorf("se requiere una imagen local")
}
func cacheDir(name string) (string, error) {
	base := os.Getenv("XDG_CACHE_HOME")
	if base == "" {
		home, err := os.UserHomeDir()
		if err != nil {
			return "", err
		}
		base = filepath.Join(home, ".cache")
	}
	dir := filepath.Join(base, "astershell", name)
	return dir, os.MkdirAll(dir, 0700)
}
func readImage(path string) (image.Image, error) {
	f, err := os.Open(path)
	if err != nil {
		return nil, err
	}
	defer f.Close()
	cfg, _, err := image.DecodeConfig(f)
	if err != nil {
		return nil, err
	}
	if cfg.Width < 1 || cfg.Height < 1 || int64(cfg.Width)*int64(cfg.Height) > 64000000 {
		return nil, fmt.Errorf("imagen demasiado grande")
	}
	if _, err = f.Seek(0, 0); err != nil {
		return nil, err
	}
	im, _, err := image.Decode(f)
	return im, err
}

// coverCrop returns a centered source rectangle with the requested aspect ratio.
func coverCrop(b image.Rectangle, w, h int) image.Rectangle {
	sw, sh := b.Dx(), b.Dy()
	if int64(sw)*int64(h) > int64(sh)*int64(w) {
		sw = sh * w / h
	} else {
		sh = sw * h / w
	}
	x, y := b.Min.X+(b.Dx()-sw)/2, b.Min.Y+(b.Dy()-sh)/2
	return image.Rect(x, y, x+sw, y+sh)
}
func savePNG(path string, im image.Image) error {
	f, err := os.CreateTemp(filepath.Dir(path), ".art-*.tmp")
	if err != nil {
		return err
	}
	defer os.Remove(f.Name())
	enc := png.Encoder{CompressionLevel: png.BestSpeed}
	if err = enc.Encode(f, im); err != nil {
		f.Close()
		return err
	}
	if err = f.Close(); err != nil {
		return err
	}
	return os.Rename(f.Name(), path)
}
func fileURL(path string) string { return (&url.URL{Scheme: "file", Path: path}).String() }
func prunePNG(dir string, keep int) {
	entries, _ := os.ReadDir(dir)
	type entry struct {
		path string
		t    time.Time
	}
	var list []entry
	for _, e := range entries {
		if !e.Type().IsRegular() || !strings.HasSuffix(e.Name(), ".png") {
			continue
		}
		info, err := e.Info()
		if err == nil {
			list = append(list, entry{filepath.Join(dir, e.Name()), info.ModTime()})
		}
	}
	sort.Slice(list, func(i, j int) bool { return list[i].t.After(list[j].t) })
	for _, e := range list[min(keep, len(list)):] {
		_ = os.Remove(e.path)
	}
}
func renderArt(args []string) error {
	if len(args) != 4 {
		return fmt.Errorf("art requiere imagen, ancho, alto y radio")
	}
	path, err := localPath(args[0])
	if err != nil {
		return err
	}
	w, e1 := strconv.Atoi(args[1])
	h, e2 := strconv.Atoi(args[2])
	r, e3 := strconv.ParseFloat(args[3], 64)
	if e1 != nil || e2 != nil || e3 != nil || w < 1 || h < 1 || w > 4096 || h > 4096 || math.IsNaN(r) || math.IsInf(r, 0) {
		return fmt.Errorf("dimensiones inválidas")
	}
	stat, err := os.Stat(path)
	if err != nil {
		return err
	}
	key, _ := json.Marshal([]any{2, path, stat.Size(), stat.ModTime().UnixNano(), w, h, r})
	sum := sha256.Sum256(key)
	dir, err := cacheDir("rendered-art")
	if err != nil {
		return err
	}
	out := filepath.Join(dir, hex.EncodeToString(sum[:])+".png")
	if _, err = os.Stat(out); os.IsNotExist(err) {
		im, err := readImage(path)
		if err != nil {
			return err
		}
		scaled := image.NewRGBA(image.Rect(0, 0, w, h))
		xdraw.CatmullRom.Scale(scaled, scaled.Bounds(), im, coverCrop(im.Bounds(), w, h), draw.Src, nil)
		mask := image.NewAlpha(scaled.Bounds())
		v := vector.NewRasterizer(w, h)
		radius := float32(math.Max(0, math.Min(r, math.Min(float64(w)*0.2/0.52, float64(h)*0.5))))
		fw, fh := float32(w), float32(h)
		v.MoveTo(fw*(0.66-0.48)/0.52, 0)
		v.LineTo(fw-radius, 0)
		v.QuadTo(fw, 0, fw, radius)
		v.LineTo(fw, fh-radius)
		v.QuadTo(fw, fh, fw-radius, fh)
		v.LineTo(0, fh)
		v.ClosePath()
		v.Draw(mask, mask.Bounds(), image.NewUniform(color.Alpha{255}), image.Point{})
		result := image.NewRGBA(scaled.Bounds())
		draw.DrawMask(result, result.Bounds(), scaled, image.Point{}, mask, image.Point{}, draw.Src)
		if err = savePNG(out, result); err != nil {
			return err
		}
		prunePNG(dir, 24)
	} else if err != nil {
		return err
	}
	return output(map[string]string{"url": fileURL(out)})
}

func collage(args []string) error {
	type source struct {
		Path string
		Size int64
		Time int64
	}
	seen := map[string]bool{}
	var sources []source
	for _, a := range args {
		p, err := localPath(a)
		if err != nil || seen[p] {
			continue
		}
		st, err := os.Stat(p)
		if err != nil || !st.Mode().IsRegular() {
			continue
		}
		seen[p] = true
		sources = append(sources, source{p, st.Size(), st.ModTime().UnixNano()})
	}
	if len(sources) == 0 {
		return output(map[string]string{"url": ""})
	}
	sort.Slice(sources, func(i, j int) bool { return sources[i].Path < sources[j].Path })
	key, _ := json.Marshal([]any{3, time.Now().Unix() / 21600, sources})
	hash := sha256.Sum256(key)
	dir, err := cacheDir("collages")
	if err != nil {
		return err
	}
	out := filepath.Join(dir, hex.EncodeToString(hash[:])+".png")
	if _, err = os.Stat(out); err == nil {
		return output(map[string]string{"url": fileURL(out)})
	}
	rng := rand.New(rand.NewSource(int64(binarySeed(hash[:]))))
	rng.Shuffle(len(sources), func(i, j int) { sources[i], sources[j] = sources[j], sources[i] })
	const size = 2048
	const tw, th = 307, 435
	const extent = 3800
	var tiles []image.Image
	for _, s := range sources {
		im, err := readImage(s.Path)
		if err != nil {
			continue
		}
		tile := image.NewRGBA(image.Rect(0, 0, tw, th))
		xdraw.CatmullRom.Scale(tile, tile.Bounds(), im, coverCrop(im.Bounds(), tw, th), draw.Src, nil)
		tiles = append(tiles, tile)
		if len(tiles) >= 36 {
			break
		}
	}
	if len(tiles) == 0 {
		return output(map[string]string{"url": ""})
	}
	sheet := image.NewRGBA(image.Rect(0, 0, extent, extent))
	order := make([]int, len(tiles))
	pos := len(order)
	for y := 0; y < extent; y += th {
		for x := 0; x < extent; x += tw {
			if pos == len(order) {
				for i := range order {
					order[i] = i
				}
				rng.Shuffle(len(order), func(i, j int) { order[i], order[j] = order[j], order[i] })
				pos = 0
			}
			tile := tiles[order[pos]]
			pos++
			draw.Draw(sheet, image.Rect(x, y, x+tw, y+th), tile, image.Point{}, draw.Src)
		}
	}
	result := image.NewRGBA(image.Rect(0, 0, size, size))
	a := 13 * math.Pi / 180
	c, s := math.Cos(a), math.Sin(a)
	center := float64(extent) / 2
	half := float64(size) / 2
	transform := f64.Aff3{c, -s, half - c*center + s*center, s, c, half - s*center - c*center}
	xdraw.BiLinear.Transform(result, transform, sheet, sheet.Bounds(), draw.Src, nil)
	if err = savePNG(out, result); err != nil {
		return err
	}
	prunePNG(dir, 4)
	return output(map[string]string{"url": fileURL(out)})
}
func binarySeed(b []byte) uint64 {
	var v uint64
	for _, x := range b[:8] {
		v = v<<8 | uint64(x)
	}
	return v
}
