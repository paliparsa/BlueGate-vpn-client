package tunservice

import (
	"fmt"
	"io"
	"os"
	"strconv"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/signing"
)

// verifyRunningExecutable reads the executed inode through /proc/<pid>/exe,
// not whatever file now sits at path, and checks those bytes against the
// signature beside the executable.
func verifyRunningExecutable(pid uint32, path string) error {
	f, err := os.Open("/proc/" + strconv.FormatUint(uint64(pid), 10) + "/exe")
	if err != nil {
		return err
	}
	defer f.Close()
	data, err := io.ReadAll(io.LimitReader(f, signing.MaxExecutableSize+1))
	if err != nil {
		return err
	}
	if int64(len(data)) > signing.MaxExecutableSize {
		return fmt.Errorf("%s is too large", path)
	}
	return signing.VerifyExecutableData(path, data)
}
