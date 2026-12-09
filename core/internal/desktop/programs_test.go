package desktop

import (
	"os"
	"path/filepath"
	"slices"
	"strings"
	"testing"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/service"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/tunapi"
)

// The running programs include this test, once each by full path, in order of
// their names, without the system's own.
func TestTheRunningProgramsAreListed(t *testing.T) {
	if !listsPrograms {
		t.Skip("no programs are listed here")
	}
	self, err := os.Executable()
	if err != nil {
		t.Fatal(err)
	}
	programs, err := runningPrograms()
	if err != nil {
		t.Fatal(err)
	}
	if !slices.ContainsFunc(programs, func(p service.RunningProgram) bool {
		return strings.EqualFold(p.Name, filepath.Base(self)) && tunapi.SameProgramPath(p.Path, self)
	}) {
		paths := make([]string, len(programs))
		for i, p := range programs {
			paths[i] = p.Path
		}
		t.Fatalf("this test (%s) is not among %d programs: %s", self, len(programs), strings.Join(paths, ", "))
	}
	seen := map[string]bool{}
	for i, p := range programs {
		key := tunapi.CanonicalProgramPath(p.Path)
		if seen[key] {
			t.Errorf("%s twice", p.Name)
		}
		seen[key] = true
		if i > 0 && strings.ToLower(programs[i-1].Name) > strings.ToLower(p.Name) {
			t.Errorf("%s before %s", programs[i-1].Name, p.Name)
		}
		if tunapi.SystemProgram(p.Path) || ownPrograms[strings.ToLower(p.Name)] {
			t.Errorf("%s (%s) is listed", p.Name, p.Path)
		}
	}
}
