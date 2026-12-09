package desktop

import (
	"slices"
	"strings"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/service"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/tunapi"
)

// ownPrograms are this app's own executables, which never skip the VPN by
// choice.
var ownPrograms = map[string]bool{
	"bluegate-vpn.exe": true, "bluegate-vpn-core.exe": true, "bluegate-vpn-tun.exe": true,
	"bluegate-vpn": true, "bluegate-vpn-core": true, "bluegate-vpn-tun": true,
}

// runningPrograms are the programs running on this computer, for the TUN
// settings' choice of programs that skip the VPN (GET /api/tun/programs):
// each once by its full executable path, without the system's own and this app's, in
// the order of their names. listProcesses gives their executables' paths.
func runningPrograms() ([]service.RunningProgram, error) {
	paths, err := listProcesses()
	if err != nil {
		return nil, err
	}
	seen := map[string]bool{}
	out := make([]service.RunningProgram, 0, len(paths))
	for _, path := range paths {
		name := path[strings.LastIndexAny(path, `/\`)+1:]
		key := tunapi.CanonicalProgramPath(path)
		if name == "" || key == "" || seen[key] || ownPrograms[strings.ToLower(name)] || tunapi.SystemProgram(path) {
			continue
		}
		seen[key] = true
		out = append(out, service.RunningProgram{Name: name, Path: path})
	}
	slices.SortFunc(out, func(a, b service.RunningProgram) int {
		if c := strings.Compare(strings.ToLower(a.Name), strings.ToLower(b.Name)); c != 0 {
			return c
		}
		return strings.Compare(strings.ToLower(a.Path), strings.ToLower(b.Path))
	})
	return out, nil
}
