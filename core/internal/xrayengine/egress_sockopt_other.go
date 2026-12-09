//go:build windows || darwin

package xrayengine

import "syscall"

// Xray itself applies tcpUserTimeout only on Linux.
func applyTCPUserTimeout(syscall.RawConn, int32) error { return nil }
