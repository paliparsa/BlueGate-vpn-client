package desktop

import (
	"context"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"strings"
	"sync"
	"time"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/service"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/signing"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/tunapi"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/version"
)

// tunServiceInspector answers the status's service health, cached a few
// seconds: the registration, binary path, and allowed user from
// tunapi.InspectInstalled, plus a real hello (running, version, this
// user allowed). Existence alone used to count as installed, so a stale
// or broken service survived every app update and was never repaired.
type tunServiceInspector struct {
	mu   sync.Mutex
	at   time.Time
	info service.TunServiceInfo
}

func (i *tunServiceInspector) inspect() service.TunServiceInfo {
	i.mu.Lock()
	defer i.mu.Unlock()
	if time.Since(i.at) < 5*time.Second && !i.at.IsZero() {
		return i.info
	}
	i.at = time.Now()
	i.info = inspectTunService()
	return i.info
}

func inspectTunService() service.TunServiceInfo {
	installed := tunapi.InspectInstalled()
	info := service.TunServiceInfo{
		Installed:      installed.Installed,
		BundledTrusted: bundledTunTrusted(),
		Problem:        installed.Problem,
	}
	if !installed.Installed {
		info.Problem = "the TUN service is not installed"
		return info
	}
	if installed.Problem != "" {
		info.LogTail = tunapi.LogTail(installed.LogPath)
		return info
	}
	ctx, cancel := context.WithTimeout(context.Background(), 3*time.Second)
	raw, err := tunDial(ctx)
	cancel()
	if err != nil {
		switch {
		case errors.Is(err, tunapi.ErrNotAllowed):
			info.Problem = "the TUN service is not installed for this user"
		case errors.Is(err, tunapi.ErrNoService):
			info.Problem = "the TUN service is installed but not running"
		default:
			info.Problem = fmt.Sprintf("the TUN service does not answer: %v", err)
		}
		info.LogTail = tunapi.LogTail(installed.LogPath)
		return info
	}
	defer raw.Close()
	conn := tunapi.NewConn(raw)
	_ = raw.SetDeadline(time.Now().Add(3 * time.Second))
	if err := conn.Send(tunapi.Hello(version.Current)); err != nil {
		info.Problem = fmt.Sprintf("talking to the TUN service failed: %v", err)
		info.LogTail = tunapi.LogTail(installed.LogPath)
		return info
	}
	reply, err := conn.Receive()
	var e *tunapi.Error
	if errors.As(err, &e) {
		info.Version = e.Version
		if e.Code == tunapi.CodeNotAllowed {
			info.Problem = "the TUN service is not installed for this user"
		} else if e.Code == tunapi.CodeNotVerified {
			info.Problem = "the TUN service refused this core because its signature could not be verified; reinstall the app"
		} else {
			info.Problem = fmt.Sprintf("the TUN service %s does not speak this app's protocol", e.Version)
		}
		info.LogTail = tunapi.LogTail(installed.LogPath)
		return info
	}
	if err != nil || reply.Type != tunapi.TypeHello {
		info.Problem = "the TUN service answered unexpectedly"
		info.LogTail = tunapi.LogTail(installed.LogPath)
		return info
	}
	info.Version = reply.Version
	if reply.Version != version.Current {
		info.Problem = fmt.Sprintf("the TUN service is version %s, this app is %s; reinstall it", reply.Version, version.Current)
		info.LogTail = tunapi.LogTail(installed.LogPath)
		return info
	}
	info.Healthy = true
	return info
}

// bundledTunTrusted verifies the TUN executable beside this core before the
// app spawns it with an administrator prompt. Unsigned developer builds keep
// their local behavior; signed builds fail closed on a missing/tampered file
// or signature.
func bundledTunTrusted() bool {
	if !signing.Available() {
		return true
	}
	exe, err := os.Executable()
	if err != nil {
		return false
	}
	bundled := filepath.Join(filepath.Dir(exe), tunapi.ExeName)
	if !strings.EqualFold(filepath.Base(bundled), tunapi.ExeName) {
		return false
	}
	_, _, err = signing.ReadVerifiedExecutable(bundled)
	return err == nil
}
