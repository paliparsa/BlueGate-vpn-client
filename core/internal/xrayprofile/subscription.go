package xrayprofile

import (
	"fmt"
	"strings"
)

// LineError records one subscription line that could not be parsed.
type LineError struct {
	Line int    // 1-based line number in the decoded body
	Text string // the offending line, truncated
	Err  error
}

func (e LineError) Error() string {
	return fmt.Sprintf("line %d: %v", e.Line, e.Err)
}

// ParseSubscription parses a subscription body: either base64-encoded
// (standard or URL-safe, padded or not) or plain share links, one per
// line. Blank lines and #-comments are skipped. Bad lines are collected
// as LineErrors without failing the whole import.
func ParseSubscription(body []byte) ([]*Profile, []LineError) {
	text := strings.TrimSpace(string(body))
	if text == "" {
		return nil, nil
	}
	if !strings.Contains(text, "://") {
		if decoded, err := decodeBase64Loose(text); err == nil {
			text = string(decoded)
		}
	}
	var profiles []*Profile
	var errs []LineError
	for i, line := range strings.Split(text, "\n") {
		line = strings.TrimSpace(line)
		if line == "" || strings.HasPrefix(line, "#") || strings.HasPrefix(line, "//") {
			continue
		}
		p, err := ParseLink(line)
		if err != nil {
			errs = append(errs, LineError{Line: i + 1, Err: err}) // never keep the line: it may carry credentials
			continue
		}
		profiles = append(profiles, p)
	}
	return profiles, errs
}
