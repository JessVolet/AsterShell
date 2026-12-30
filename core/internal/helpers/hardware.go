package helpers

import (
	"bufio"
	"fmt"
	"os"
	"path/filepath"
	"runtime"
	"sort"
	"strconv"
	"strings"

	"golang.org/x/sys/unix"
)

type hardwareReport struct {
	CPU         cpuInfo          `json:"cpu"`
	Memory      memoryInfo       `json:"memory"`
	Kernel      string           `json:"kernel"`
	Disks       []diskInfo       `json:"disks"`
	Filesystems []filesystemInfo `json:"filesystems"`
	Warnings    []string         `json:"warnings"`
}

type cpuInfo struct {
	Model        string `json:"model"`
	Architecture string `json:"architecture"`
	LogicalCores int    `json:"logicalCores"`
}

type memoryInfo struct {
	TotalBytes     uint64 `json:"totalBytes"`
	AvailableBytes uint64 `json:"availableBytes"`
}

type diskInfo struct {
	Name            string `json:"name"`
	Model           string `json:"model"`
	SizeBytes       uint64 `json:"sizeBytes"`
	Removable       bool   `json:"removable"`
	Rotational      bool   `json:"rotational"`
	RotationalKnown bool   `json:"rotationalKnown"`
}

type filesystemInfo struct {
	Source         string `json:"source"`
	Target         string `json:"target"`
	Type           string `json:"type"`
	TotalBytes     uint64 `json:"totalBytes"`
	AvailableBytes uint64 `json:"availableBytes"`
}

func hardware(args []string) error {
	if len(args) != 0 {
		return fmt.Errorf("hardware no acepta argumentos")
	}
	return output(readHardware())
}

func readHardware() hardwareReport {
	report := hardwareReport{
		CPU:         cpuInfo{Architecture: runtime.GOARCH, LogicalCores: runtime.NumCPU()},
		Disks:       []diskInfo{},
		Filesystems: []filesystemInfo{},
		Warnings:    []string{},
	}
	if data, err := os.ReadFile("/proc/cpuinfo"); err == nil {
		report.CPU.Model = parseCPUModel(string(data))
	} else {
		report.Warnings = append(report.Warnings, "No se pudo consultar el modelo del procesador.")
	}
	if report.CPU.Model == "" {
		report.Warnings = append(report.Warnings, "El sistema no publicó el modelo del procesador.")
	}
	if data, err := os.ReadFile("/proc/meminfo"); err == nil {
		report.Memory = parseMemoryInfo(string(data))
	} else {
		report.Warnings = append(report.Warnings, "No se pudo consultar la memoria.")
	}
	if report.Memory.TotalBytes == 0 {
		report.Warnings = append(report.Warnings, "El sistema no publicó la memoria total.")
	}
	if data, err := os.ReadFile("/proc/sys/kernel/osrelease"); err == nil {
		report.Kernel = strings.TrimSpace(string(data))
	}
	report.Disks = readDisks("/sys/block")
	if entries, err := os.ReadDir("/sys/block"); err != nil {
		report.Warnings = append(report.Warnings, "No se pudo consultar el inventario de discos.")
	} else if len(entries) > 0 && len(report.Disks) == 0 {
		report.Warnings = append(report.Warnings, "No se encontraron datos de discos.")
	}
	report.Filesystems = readFilesystems("/proc/self/mounts")
	if report.Filesystems == nil {
		report.Filesystems = []filesystemInfo{}
		report.Warnings = append(report.Warnings, "No se pudo consultar el espacio de los volúmenes montados.")
	}
	return report
}

func parseCPUModel(data string) string {
	scanner := bufio.NewScanner(strings.NewReader(data))
	fallback := ""
	for scanner.Scan() {
		key, value, ok := strings.Cut(scanner.Text(), ":")
		if !ok {
			continue
		}
		switch strings.TrimSpace(key) {
		case "model name", "cpu model":
			return strings.TrimSpace(value)
		case "Hardware":
			if fallback == "" {
				fallback = strings.TrimSpace(value)
			}
		}
	}
	return fallback
}

func parseMemoryInfo(data string) memoryInfo {
	values := make(map[string]uint64)
	scanner := bufio.NewScanner(strings.NewReader(data))
	for scanner.Scan() {
		key, value, ok := strings.Cut(scanner.Text(), ":")
		if !ok {
			continue
		}
		fields := strings.Fields(value)
		if len(fields) == 0 {
			continue
		}
		amount, err := strconv.ParseUint(fields[0], 10, 64)
		if err != nil {
			continue
		}
		if len(fields) > 1 && fields[1] == "kB" {
			amount *= 1024
		}
		values[key] = amount
	}
	available := values["MemAvailable"]
	if available == 0 {
		available = values["MemFree"] + values["Buffers"] + values["Cached"]
	}
	return memoryInfo{TotalBytes: values["MemTotal"], AvailableBytes: available}
}

func readDisks(sysBlock string) []diskInfo {
	entries, err := os.ReadDir(sysBlock)
	if err != nil {
		return nil
	}
	disks := make([]diskInfo, 0, len(entries))
	for _, entry := range entries {
		if isVirtualBlockDevice(entry.Name()) {
			continue
		}
		root := filepath.Join(sysBlock, entry.Name())
		info, err := os.Stat(root) // /sys/block entries are normally symlinks.
		if err != nil || !info.IsDir() {
			continue
		}
		sectors, _ := readUint(filepath.Join(root, "size"))
		model, _ := os.ReadFile(filepath.Join(root, "device", "model"))
		removable, _ := readUint(filepath.Join(root, "removable"))
		rotational, rotationalErr := readUint(filepath.Join(root, "queue", "rotational"))
		disks = append(disks, diskInfo{
			Name:            entry.Name(),
			Model:           strings.TrimSpace(string(model)),
			SizeBytes:       sectors * 512,
			Removable:       removable != 0,
			Rotational:      rotational != 0,
			RotationalKnown: rotationalErr == nil,
		})
	}
	sort.Slice(disks, func(i, j int) bool { return disks[i].Name < disks[j].Name })
	return disks
}

func readUint(path string) (uint64, error) {
	data, err := os.ReadFile(path)
	if err != nil {
		return 0, err
	}
	return strconv.ParseUint(strings.TrimSpace(string(data)), 10, 64)
}

func readFilesystems(mountsPath string) []filesystemInfo {
	file, err := os.Open(mountsPath)
	if err != nil {
		return nil
	}
	defer file.Close()

	filesystems := []filesystemInfo{}
	seen := make(map[string]bool)
	scanner := bufio.NewScanner(file)
	for scanner.Scan() {
		fields := strings.Fields(scanner.Text())
		if len(fields) < 3 || isPseudoFilesystem(fields[2]) {
			continue
		}
		source, target, fsType := unescapeMountField(fields[0]), unescapeMountField(fields[1]), fields[2]
		if seen[target] {
			continue
		}
		var stat unix.Statfs_t
		if err := unix.Statfs(target, &stat); err != nil || stat.Bsize <= 0 || stat.Blocks == 0 {
			continue
		}
		blockSize := uint64(stat.Bsize)
		filesystems = append(filesystems, filesystemInfo{
			Source:         source,
			Target:         target,
			Type:           fsType,
			TotalBytes:     uint64(stat.Blocks) * blockSize,
			AvailableBytes: uint64(stat.Bavail) * blockSize,
		})
		seen[target] = true
	}
	if scanner.Err() != nil {
		return nil
	}
	sort.Slice(filesystems, func(i, j int) bool { return filesystems[i].Target < filesystems[j].Target })
	return filesystems
}

func unescapeMountField(value string) string {
	replacer := strings.NewReplacer(`\040`, " ", `\011`, "\t", `\012`, "\n", `\134`, `\`)
	return replacer.Replace(value)
}

func isPseudoFilesystem(fsType string) bool {
	switch fsType {
	case "proc", "sysfs", "devtmpfs", "devpts", "tmpfs", "cgroup", "cgroup2",
		"securityfs", "debugfs", "tracefs", "pstore", "configfs", "fusectl",
		"mqueue", "autofs", "ramfs", "bpf", "hugetlbfs", "binfmt_misc",
		"efivarfs", "selinuxfs", "rpc_pipefs", "fuse.portal",
		"fuse.gvfsd-fuse":
		return true
	default:
		return false
	}
}

func isVirtualBlockDevice(name string) bool {
	return strings.HasPrefix(name, "loop") || strings.HasPrefix(name, "ram") ||
		strings.HasPrefix(name, "zram")
}

type pathStorage struct {
	Path           string `json:"path"`
	Mount          string `json:"mount,omitempty"`
	TotalBytes     uint64 `json:"totalBytes"`
	AvailableBytes uint64 `json:"availableBytes"`
	Error          string `json:"error,omitempty"`
}

func storageForPaths(paths []string) error {
	mounts := readFilesystems("/proc/self/mounts")
	result := []pathStorage{}
	for _, path := range paths {
		item := pathStorage{Path: path}
		if !filepath.IsAbs(path) {
			item.Error = "La ruta debe ser absoluta"
			result = append(result, item)
			continue
		}
		resolved, err := filepath.EvalSymlinks(path)
		if err != nil {
			item.Error = "Ruta ausente o inaccesible"
			result = append(result, item)
			continue
		}
		var stat unix.Statfs_t
		if err := unix.Statfs(resolved, &stat); err != nil {
			item.Error = "No se pudo consultar el volumen"
		} else {
			item.TotalBytes = stat.Blocks * uint64(stat.Bsize)
			item.AvailableBytes = stat.Bavail * uint64(stat.Bsize)
			for _, mount := range mounts {
				prefix := strings.TrimSuffix(mount.Target, "/") + "/"
				if (resolved == mount.Target || strings.HasPrefix(resolved, prefix)) && len(mount.Target) > len(item.Mount) {
					item.Mount = mount.Target
				}
			}
		}
		result = append(result, item)
	}
	return output(result)
}
