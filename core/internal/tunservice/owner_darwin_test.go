package tunservice

import (
	"net/netip"
	"testing"
)

func TestLsofOwner(t *testing.T) {
	out := []byte("p111\nn198.18.0.1:50000->1.1.1.1:443\n" +
		"p222\nn198.18.0.1:50001->1.1.1.1:3478\n" +
		"p333\nn*:50002\n" +
		"p444\nn[fdfe:dcba:9876::1]:50003->[2606:4700:4700::1111]:3478\n")
	for _, c := range []struct {
		udp    bool
		source string
		pid    int
		ok     bool
	}{
		{false, "198.18.0.1:50000", 111, true},
		{true, "198.18.0.1:50001", 222, true},
		{true, "198.18.0.1:50002", 333, true}, // bound to any address
		{false, "198.18.0.1:50002", 0, false}, // TCP needs the address itself
		{true, "[fdfe:dcba:9876::1]:50003", 444, true},
		{true, "198.18.0.1:50009", 0, false},
	} {
		pid, ok := lsofOwner(out, c.udp, netip.MustParseAddrPort(c.source))
		if pid != c.pid || ok != c.ok {
			t.Errorf("lsofOwner(udp=%v, %s) = %d, %v; want %d, %v", c.udp, c.source, pid, ok, c.pid, c.ok)
		}
	}
	// A wildcard socket listed first must not take the identity of the
	// program bound to the exact address.
	wildcardFirst := []byte("p555\nn*:50000\n" +
		"p666\nn198.18.0.1:50000->1.1.1.1:3478\n")
	if pid, ok := lsofOwner(wildcardFirst, true, netip.MustParseAddrPort("198.18.0.1:50000")); pid != 666 || !ok {
		t.Errorf("lsofOwner with a wildcard first = %d, %v; want 666, true", pid, ok)
	}
}
