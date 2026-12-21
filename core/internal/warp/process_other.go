//go:build !windows

package warp

import (
	"os/exec"
	"syscall"
)

// prepareProcess puts the engine in its own process group so killing
// it also kills the Psiphon helper it spawned; an orphaned helper
// would keep holding the tunnel and the state directory.
func prepareProcess(cmd *exec.Cmd) {
	cmd.SysProcAttr = &syscall.SysProcAttr{Setpgid: true}
}

func killProcessTree(cmd *exec.Cmd) {
	if cmd.Process == nil {
		return
	}
	if err := syscall.Kill(-cmd.Process.Pid, syscall.SIGKILL); err != nil {
		_ = cmd.Process.Kill()
	}
}
