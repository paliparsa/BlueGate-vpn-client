package tunapi

import (
	"runtime"
	"testing"
)

func TestProgramsMatchOnlyByCanonicalPath(t *testing.T) {
	if runtime.GOOS == "windows" {
		if !SameProgramPath(`C:\Games\Steam\steam.exe`, `c:/games/steam/../steam/STEAM.EXE`) {
			t.Fatal("the same Windows path did not match")
		}
		if SameProgramPath(`C:\Games\Steam\steam.exe`, `C:\Users\u\steam.exe`) {
			t.Fatal("a same-name program in another folder matched")
		}
	} else {
		if !SameProgramPath("/opt/steam/steam", "/opt/steam/../steam/steam") {
			t.Fatal("the same path did not match")
		}
		if SameProgramPath("/opt/steam/steam", "/home/u/steam") {
			t.Fatal("a same-name program in another folder matched")
		}
	}
	for _, bad := range []string{"", "steam.exe", "steam*", "../steam", "*game*"} {
		if CanonicalProgramPath(bad) != "" {
			t.Errorf("CanonicalProgramPath(%q) was accepted as an identity", bad)
		}
	}
}

func TestTheSystemsOwnPrograms(t *testing.T) {
	var cases map[string]bool
	switch runtime.GOOS {
	case "windows":
		t.Setenv("SystemRoot", `C:\Windows`)
		cases = map[string]bool{
			`C:\Windows\System32\svchost.exe`:                    true,
			`c:\windows\system32\svchost.exe`:                    true,
			`C:\Windows`:                                         false,
			`C:\WindowsApps\x.exe`:                               false,
			`C:\Program Files\WindowsApps\Telegram\Telegram.exe`: false,
		}
	case "linux":
		cases = map[string]bool{
			"/usr/sbin/chronyd":                            true,
			"/usr/lib/systemd/systemd-resolved":            true,
			"/usr/bin/telegram-desktop":                    false,
			"/opt/discord/Discord":                         false,
			"/home/u/.local/share/Steam/ubuntu12_32/steam": false,
		}
	case "darwin":
		cases = map[string]bool{
			"/usr/sbin/mDNSResponder":                            true,
			"/usr/libexec/timed":                                 true,
			"/System/Library/CoreServices/Finder.app/x":          true,
			"/Applications/Telegram.app/Contents/MacOS/Telegram": false,
		}
	default:
		t.Skip("no system programs are known here")
	}
	for path, want := range cases {
		if got := SystemProgram(path); got != want {
			t.Errorf("SystemProgram(%q) = %v, want %v", path, got, want)
		}
	}
}
