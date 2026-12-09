//go:build !linux

package tunservice

// verifyRunningExecutable checks the signed file at the kernel-reported
// process path. Windows QueryFullProcessImageName and macOS proc_pidpath
// report the real image path (not argv[0]).
func verifyRunningExecutable(_ uint32, path string) error {
	_, _, err := readSigned(path)
	return err
}
