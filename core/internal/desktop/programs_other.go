//go:build !windows && !linux && !darwin

package desktop

import "errors"

// listsPrograms: no program skips the VPN here, so none are listed.
const listsPrograms = false

func listProcesses() ([]string, error) { return nil, errors.ErrUnsupported }
