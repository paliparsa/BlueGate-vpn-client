package desktop

import (
	"embed"
	"encoding/base64"
	"runtime"
	"strings"
)

// The icons are base64 text in the repository (app/tool/app_icons.py
// makes them from app/tool/logo.b64; the binary files beside them are
// decoded at build time for the platforms that need files). Embedding
// the text and decoding here means a plain `go build` — Docker, a
// core-only build — carries the current logo too.

//go:embed appicon.ico.b64
var appIconICOBase64 string

// AppIconICO is the program's icon in the sizes Windows uses: the
// executable's resources (tools/winres).
var AppIconICO = decodeIcon(appIconICOBase64)

//go:embed tray/*.b64
var trayFiles embed.FS

// Tray icon names.
const (
	iconRunning       = "running"
	iconRunningAsleep = "running-asleep" // running without a connection to Mozilla
	iconSet           = "set"            // running while Windows uses the proxy
	iconSetAsleep     = "set-asleep"
	iconWaiting       = "waiting"
	iconError         = "error"
	iconOff           = "off"
)

func decodeIcon(encoded string) []byte {
	data, _ := base64.StdEncoding.DecodeString(
		strings.Join(strings.Fields(encoded), ""))
	return data
}

// trayIcon is the named tray icon in this system's format: the logo
// with a dot of the state's color. Windows takes the .ico files
// (several sizes), the other systems the 32 px .png files.
func trayIcon(name string) []byte {
	ext := ".png"
	if runtime.GOOS == "windows" {
		ext = ".ico"
	}
	data, _ := trayFiles.ReadFile("tray/" + name + ext + ".b64")
	return decodeIcon(string(data))
}
