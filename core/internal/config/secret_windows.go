//go:build windows

package config

import (
	"encoding/base64"
	"errors"
	"unsafe"

	"golang.org/x/sys/windows"
)

// DPAPI wrapping for the account the core runs as (package 7).
var dpapiEntropy = []byte("BlueGate xray link key v1")

func dpapi(protect bool, in []byte) ([]byte, error) {
	inBlob := windows.DataBlob{
		Size: uint32(len(in)),
		Data: &in[0],
	}
	entropy := windows.DataBlob{
		Size: uint32(len(dpapiEntropy)),
		Data: &dpapiEntropy[0],
	}
	var out windows.DataBlob
	var err error
	if protect {
		name, _ := windows.UTF16PtrFromString("BlueGate VPN Xray link key")
		err = windows.CryptProtectData(&inBlob, name, &entropy, 0, nil, 0, &out)
	} else {
		err = windows.CryptUnprotectData(&inBlob, nil, &entropy, 0, nil, 0, &out)
	}
	if err != nil {
		return nil, err
	}
	defer windows.LocalFree(windows.Handle(unsafe.Pointer(out.Data)))
	result := make([]byte, out.Size)
	copy(result, unsafe.Slice(out.Data, out.Size))
	return result, nil
}

func wrapDataKey(dir string, key []byte) (string, error) {
	sealed, err := dpapi(true, key)
	if err != nil {
		return wrapDataKeyFile(dir, key)
	}
	return "dpapi:" + base64.StdEncoding.EncodeToString(sealed), nil
}

func unwrapDataKey(dir, wrapped string) ([]byte, error) {
	if len(wrapped) > 6 && wrapped[:6] == "dpapi:" {
		sealed, err := base64.StdEncoding.DecodeString(wrapped[6:])
		if err != nil {
			return nil, errors.New("bad wrapped key")
		}
		key, err := dpapi(false, sealed)
		if err != nil || len(key) != 32 {
			return nil, errors.New("DPAPI could not unwrap the key")
		}
		return key, nil
	}
	return unwrapDataKeyFile(dir, wrapped)
}
