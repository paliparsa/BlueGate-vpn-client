//go:build !bluegate_server

package service

// StandaloneCore is false in the consumer build bundled with the
// app: it only serves the app, behind the entitlement gate. The
// headless server is a separate build (bluegate_server tag) with
// its own data folder and dashboard login.
const StandaloneCore = false
