package logx

import (
	"strings"
	"testing"
)

// A server address is masked (host hidden, port and a correlation
// hash kept) unless the log is verbose.
func TestServer(t *testing.T) {
	Verbose.Store(false)
	got := Server("myserver.example.com:443")
	if strings.Contains(got, "myserver") || strings.Contains(got, "example") {
		t.Fatalf("address leaked: %q", got)
	}
	if !strings.HasPrefix(got, "my****om#") || !strings.HasSuffix(got, ":443") {
		t.Fatalf("masked form %q", got)
	}
	if Server("myserver.example.com:443") != got {
		t.Fatal("same server must mask the same way")
	}
	if Server("other.example.com:443") == got {
		t.Fatal("different servers must not mask alike")
	}
	if name := Server("My Profile Name"); strings.Contains(name, "Profile") {
		t.Fatalf("profile name leaked: %q", name)
	}
	if Server("") != "" {
		t.Fatal("empty stays empty")
	}
	Verbose.Store(true)
	defer Verbose.Store(false)
	if Server("myserver.example.com:443") != "myserver.example.com:443" {
		t.Fatal("verbose log keeps the address")
	}
}
