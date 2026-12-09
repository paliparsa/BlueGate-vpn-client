package tunapi

import (
	"os"
	"path/filepath"
	"sort"
	"strings"
)

// InstalledInfo is what can be known about the installed service without
// talking to it: whether it exists, the binary its registration points
// at, and a problem already visible there. The desktop core adds the
// hello check (running, version, this user allowed) on top.
type InstalledInfo struct {
	Installed  bool
	BinaryPath string
	LogPath    string
	Problem    string
}

// InspectInstalled reads the service registration (Windows SCM, the
// systemd unit, the launchd plist). A service that merely exists but
// points at a missing or wrong binary, is stopped, or does not allow
// this user reports a Problem, so the app repairs it instead of
// trusting it forever.
func InspectInstalled() InstalledInfo {
	info := platformInspect()
	if info.Installed && info.Problem == "" {
		if info.BinaryPath == "" {
			info.Problem = "the TUN service registration names no binary"
		} else if st, err := os.Stat(info.BinaryPath); err != nil || st.IsDir() {
			info.Problem = "the TUN service binary is missing: " + info.BinaryPath
		}
	}
	if info.LogPath == "" && info.BinaryPath != "" {
		info.LogPath = newestLog(filepath.Join(filepath.Dir(info.BinaryPath), "logs"))
	}
	return info
}

func newestLog(dir string) string {
	entries, err := os.ReadDir(dir)
	if err != nil {
		return ""
	}
	type logFile struct {
		path string
		mod  int64
	}
	var logs []logFile
	for _, e := range entries {
		if e.IsDir() || !strings.HasSuffix(strings.ToLower(e.Name()), ".log") {
			continue
		}
		if st, err := e.Info(); err == nil {
			logs = append(logs, logFile{filepath.Join(dir, e.Name()), st.ModTime().UnixNano()})
		}
	}
	sort.Slice(logs, func(i, j int) bool { return logs[i].mod > logs[j].mod })
	if len(logs) == 0 {
		return ""
	}
	return logs[0].path
}

// LogTail is the last lines of a service log, bounded, for the status:
// the real reason a TUN failed, where the app can show it.
func LogTail(path string) string {
	if path == "" {
		return ""
	}
	f, err := os.Open(path)
	if err != nil {
		return ""
	}
	defer f.Close()
	st, err := f.Stat()
	if err != nil {
		return ""
	}
	const max = 4096
	start := st.Size() - max
	if start < 0 {
		start = 0
	}
	buf := make([]byte, st.Size()-start)
	if _, err := f.ReadAt(buf, start); err != nil && len(buf) == 0 {
		return ""
	}
	lines := strings.Split(strings.TrimSpace(string(buf)), "\n")
	if len(lines) > 12 {
		lines = lines[len(lines)-12:]
	}
	return strings.TrimSpace(strings.Join(lines, "\n"))
}
