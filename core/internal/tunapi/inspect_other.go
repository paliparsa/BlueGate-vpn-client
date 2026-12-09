//go:build !windows && !linux && !darwin

package tunapi

func platformInspect() InstalledInfo { return InstalledInfo{} }
