package desktop

import (
	"os/exec"
	"strconv"
	"strings"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/tunapi"
)

// listsPrograms: runningPrograms works here.
const listsPrograms = true

// listProcesses is the executable of each process whose path this user may
// read (kern.procargs2, through tunapi.ProcessPath); another user's is
// left out.
func listProcesses() ([]string, error) {
	out, err := exec.Command("/bin/ps", "-axo", "pid=").Output()
	if err != nil {
		return nil, err
	}
	var paths []string
	for _, field := range strings.Fields(string(out)) {
		pid, err := strconv.Atoi(field)
		if err != nil || pid <= 0 {
			continue
		}
		if path, err := tunapi.ProcessPath(uint32(pid)); err == nil {
			paths = append(paths, path)
		}
	}
	return paths, nil
}
