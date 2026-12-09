//go:build linux && !android

package xrayengine

import (
	"syscall"

	"golang.org/x/sys/unix"
)

func applyTCPUserTimeout(c syscall.RawConn, timeout int32) error {
	var err error
	_ = c.Control(func(fd uintptr) {
		err = syscall.SetsockoptInt(int(fd), syscall.IPPROTO_TCP, unix.TCP_USER_TIMEOUT, int(timeout))
	})
	return err
}
