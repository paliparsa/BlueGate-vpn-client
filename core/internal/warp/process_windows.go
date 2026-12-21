//go:build windows

package warp

import (
	"context"
	"os/exec"
	"strconv"
	"time"
)

// prepareProcess: hideWindow already set the creation flags; the
// tree kill below handles the helper child.
func prepareProcess(cmd *exec.Cmd) {}

// killProcessTree ends the engine and the Psiphon helper it spawned
// (taskkill /T), bounded so a stuck taskkill cannot hang cleanup.
func killProcessTree(cmd *exec.Cmd) {
	if cmd.Process == nil {
		return
	}
	ctx, cancel := context.WithTimeout(context.Background(), 3*time.Second)
	defer cancel()
	kill := exec.CommandContext(ctx, "taskkill", "/PID", strconv.Itoa(cmd.Process.Pid), "/T", "/F")
	hideWindow(kill)
	if err := kill.Run(); err != nil {
		_ = cmd.Process.Kill()
	}
}
