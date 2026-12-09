package proxy

import (
	"io"
	"net"
	"sync"
)

// ownedCloser unregisters itself when closed, so an engine can
// force-close exactly the connections it still owns.
type ownedCloser struct {
	io.Closer
	onClose func()
	once    sync.Once
}

func (c *ownedCloser) Close() error {
	err := c.Closer.Close()
	c.once.Do(c.onClose)
	return err
}

type ownedConn struct {
	net.Conn
	onClose func()
	once    sync.Once
}

func (c *ownedConn) Close() error {
	err := c.Conn.Close()
	c.once.Do(c.onClose)
	return err
}

func (c *ownedConn) Route() string {
	if r, ok := c.Conn.(interface{ Route() string }); ok {
		return r.Route()
	}
	return ""
}

type halfClosingTrackedConn struct{ *ownedConn }

func (c halfClosingTrackedConn) CloseWrite() error {
	return c.Conn.(interface{ CloseWrite() error }).CloseWrite()
}

func wrapOwnedConn(conn net.Conn, onClose func()) net.Conn {
	t := &ownedConn{Conn: conn, onClose: onClose}
	if _, ok := conn.(interface{ CloseWrite() error }); ok {
		return halfClosingTrackedConn{t}
	}
	return t
}

type ownedUDPTunnel struct {
	UDPTunnel
	onClose func()
	once    sync.Once
}

func (t *ownedUDPTunnel) Close() error {
	err := t.UDPTunnel.Close()
	t.once.Do(t.onClose)
	return err
}

func (t *ownedUDPTunnel) Route() string {
	if r, ok := t.UDPTunnel.(interface{ Route() string }); ok {
		return r.Route()
	}
	return ""
}
