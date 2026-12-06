package desktop

import (
	"bytes"
	"image/png"
	"testing"
)

// Every tray state has its icon in both formats (base64 text in the
// repository, decoded at runtime): a 32 px PNG of the logo and an ICO.
func TestTrayIcons(t *testing.T) {
	if !bytes.Equal(AppIconICO[:4], []byte{0, 0, 1, 0}) {
		t.Fatal("AppIconICO is not an ICO file")
	}
	for _, name := range []string{iconRunning, iconRunningAsleep, iconSet, iconSetAsleep, iconWaiting, iconError, iconOff} {
		raw, err := trayFiles.ReadFile("tray/" + name + ".png.b64")
		if err != nil {
			t.Fatal(err)
		}
		img, err := png.Decode(bytes.NewReader(decodeIcon(string(raw))))
		if err != nil {
			t.Fatalf("%s: %v", name, err)
		}
		if b := img.Bounds(); b.Dx() != 32 || b.Dy() != 32 {
			t.Fatalf("%s: size %v", name, b)
		}
		if _, _, _, a := img.At(0, 0).RGBA(); a != 0 {
			t.Fatalf("%s: the corner should be transparent", name)
		}
		// The logo is blue: the blue channel leads somewhere central.
		_, g, b, _ := img.At(16, 6).RGBA()
		if b>>8 < 0x80 || b <= g {
			t.Fatalf("%s: the top should be the logo's blue", name)
		}
		icoRaw, err := trayFiles.ReadFile("tray/" + name + ".ico.b64")
		if err != nil {
			t.Fatal(err)
		}
		if ico := decodeIcon(string(icoRaw)); !bytes.Equal(ico[:4], []byte{0, 0, 1, 0}) {
			t.Fatalf("%s: not an ICO file", name)
		}
		if len(trayIcon(name)) == 0 {
			t.Fatalf("%s: no icon for this system", name)
		}
	}
}
