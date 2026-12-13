package core

import (
	"fmt"
	"os"
	"path/filepath"
	"runtime"
	"time"

	"github.com/metacubex/mihomo/constant"
)

// The packet tunnel extension can be killed mid-setup (jetsam) before
// any error reaches the app; the last stage note left in the app group
// is the only evidence. The provider writes the same file, so the Go
// stages continue its sequence. Memory figures come first in the text
// because the app banner truncates long messages.
var setupStageStart = time.Now()

func recordSetupStagef(format string, args ...any) {
	recordSetupStage(fmt.Sprintf(format, args...))
}

func recordSetupStage(stage string) {
	if runtime.GOOS != "ios" {
		return
	}
	var stats runtime.MemStats
	runtime.ReadMemStats(&stats)
	note := fmt.Sprintf(
		"stage: %s | heap %dMB sys %dMB | +%ds",
		stage,
		stats.HeapInuse>>20,
		stats.Sys>>20,
		int(time.Since(setupStageStart).Seconds()),
	)
	home := constant.Path.HomeDir()
	if home == "" {
		return
	}
	_ = os.WriteFile(
		filepath.Join(home, "tunnel-error.txt"),
		[]byte(note),
		0o644,
	)
}

// Geo data files the app extracts from its assets into the home dir.
// The names match the Dart constants; mihomo looks them up
// case-insensitively.
var geoAssetFiles = map[string][]string{
	"geosite": {"GEOSITE.dat", "GeoSite.dat"},
	"geoip":   {"GEOIP.dat", "GeoIP.dat"},
	"mmdb":    {"GEOIP.metadb", "geoip.metadb", "Country.mmdb"},
	"asn":     {"ASN.mmdb"},
}

func geoFilePresent(kind string) bool {
	home := constant.Path.HomeDir()
	if home == "" {
		return false
	}
	for _, name := range geoAssetFiles[kind] {
		if info, err := os.Stat(filepath.Join(home, name)); err == nil && info.Size() > 0 {
			return true
		}
	}
	return false
}
