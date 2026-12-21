package service

import (
	"archive/zip"
	"bytes"
	"crypto/aes"
	"crypto/cipher"
	"crypto/rand"
	"crypto/sha256"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"io/fs"
	"net/http"
	"os"
	"path/filepath"
	"regexp"
	"runtime"
	"strings"
	"time"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/accounts"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/logx"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/version"
	"golang.org/x/crypto/bcrypt"
	"golang.org/x/crypto/pbkdf2"
)

// A backup is an encrypted zip file (format 2): backup.json describes it
// and payload.enc holds the allowlisted account/settings files sealed with
// AES-256-GCM under a key derived from the user's passphrase. Session and
// machine keys (dashboard.key, local token, WARP identity, logs, routing
// lists and profile/license files) never travel. Legacy plaintext backups
// can still be imported, but new exports are never plaintext.

const (
	backupInfoName = "backup.json"
	backupFormat   = 2
	// maxBackupSize bounds a backup taken in: accounts and settings are a
	// few kilobytes.
	maxBackupSize = 16 << 20
	// maxBackupFile bounds one account file read from a backup.
	maxBackupFile       = 1 << 20
	backupPayloadName   = "payload.enc"
	backupKDFRounds     = 600000
	minBackupPassphrase = 12
)

var errBackupPassphrase = errors.New("backup passphrase required or incorrect")

// backupSkipped names the data folder's entries a backup leaves out.
var backupSkipped = map[string]bool{
	"logs":         true,
	"routing":      true,
	"update":       true,
	statusFileName: true,
	localTokenName: true,
}

// backupAccountFile matches an account file in a backup, at its root or
// under one folder (a data folder zipped by hand), and captures its path
// below accounts/.
var backupAccountFile = regexp.MustCompile(`(?:^|/)accounts/(secret\.key|[A-Za-z0-9_-]{1,64}/(?:account|credentials)\.json)$`)

// backupInfo is backup.json.
type backupInfo struct {
	App       string    `json:"app"`
	Format    int       `json:"format"`
	Version   string    `json:"version"`
	Created   time.Time `json:"created"`
	System    string    `json:"system"`
	Accounts  int       `json:"accounts"`
	Encrypted bool      `json:"encrypted,omitempty"`
}

// backupAccount is an account found in a backup.
type backupAccount struct {
	Email       string `json:"email"`
	HasPassword bool   `json:"has_password"`
	// Exists says this device has the account already: taking the backup
	// in gives it the backup's sign-in.
	Exists bool `json:"exists"`
}

// backupContents is what a backup holds, for the app to show before it is
// taken in.
type backupContents struct {
	Info      *backupInfo     `json:"info,omitempty"`
	Accounts  []backupAccount `json:"accounts"`
	Encrypted bool            `json:"encrypted"`
}

// backupFileName is the name a backup is saved under.
func backupFileName(now time.Time) string {
	return "BlueGate-VPN-backup-" + now.Format("2006-01-02_15-04-05") + ".zip"
}

// backupAllowed is the export allowlist. Anything not named here —
// dashboard/session keys, local token, WARP identity, logs, routing,
// usage/state, xray-profiles/license data — stays on this device.
func backupAllowed(rel string) bool {
	if rel == "config.json" || rel == "app-settings.json" {
		return true
	}
	return backupAccountFile.MatchString(rel)
}

// writeBackup writes an encrypted backup. The passphrase is required;
// there is no plaintext export path.
func (d *Daemon) writeBackup(w io.Writer, passphrase string) error {
	if len(passphrase) < minBackupPassphrase || len(passphrase) > 256 {
		return fmt.Errorf("backup passphrase must have at least %d characters", minBackupPassphrase)
	}
	list, err := d.store.List()
	if err != nil {
		return err
	}
	var inner bytes.Buffer
	zw := zip.NewWriter(&inner)
	info, _ := json.MarshalIndent(backupInfo{
		App: "BlueGate VPN", Format: backupFormat, Version: version.Current,
		Created: time.Now().UTC().Truncate(time.Second), System: runtime.GOOS,
		Accounts: len(list), Encrypted: true,
	}, "", "  ")
	if err := writeZipEntry(zw, backupInfoName, time.Now(), bytes.NewReader(info)); err != nil {
		return err
	}
	root := d.paths.Dir
	err = filepath.WalkDir(root, func(path string, entry fs.DirEntry, err error) error {
		if err != nil {
			if errors.Is(err, fs.ErrNotExist) {
				return nil
			}
			return err
		}
		if path == root {
			return nil
		}
		rel, err := filepath.Rel(root, path)
		if err != nil {
			return err
		}
		rel = filepath.ToSlash(rel)
		if entry.IsDir() {
			if rel != "accounts" && !strings.HasPrefix(rel, "accounts/") {
				return fs.SkipDir
			}
			return nil
		}
		if !entry.Type().IsRegular() || !backupAllowed(rel) {
			return nil
		}
		stat, err := entry.Info()
		if err != nil {
			return nil
		}
		f, err := os.Open(path)
		if err != nil {
			if errors.Is(err, fs.ErrNotExist) {
				return nil
			}
			return err
		}
		defer f.Close()
		if rel == "config.json" {
			// Aether/Psiphon settings (hidden preset endpoint, pencil
			// endpoints) never travel in a backup.
			data, err := io.ReadAll(io.LimitReader(f, maxBackupFile))
			if err != nil {
				return err
			}
			var obj map[string]json.RawMessage
			if json.Unmarshal(data, &obj) == nil {
				delete(obj, "aether")
				if cleaned, err := json.Marshal(obj); err == nil {
					data = cleaned
				}
			}
			return writeZipEntry(zw, rel, stat.ModTime(), bytes.NewReader(data))
		}
		return writeZipEntry(zw, rel, stat.ModTime(), f)
	})
	if err != nil {
		zw.Close()
		return err
	}
	if err := zw.Close(); err != nil {
		return err
	}
	sealed, err := sealBackup(inner.Bytes(), passphrase)
	if err != nil {
		return err
	}
	outer := zip.NewWriter(w)
	if err := writeZipEntry(outer, backupInfoName, time.Now(), bytes.NewReader(info)); err != nil {
		return err
	}
	if err := writeZipEntry(outer, backupPayloadName, time.Now(), bytes.NewReader(sealed)); err != nil {
		return err
	}
	return outer.Close()
}

func sealBackup(plain []byte, passphrase string) ([]byte, error) {
	salt := make([]byte, 16)
	if _, err := rand.Read(salt); err != nil {
		return nil, err
	}
	key := pbkdf2.Key([]byte(passphrase), salt, backupKDFRounds, 32, sha256.New)
	block, err := aes.NewCipher(key)
	if err != nil {
		return nil, err
	}
	gcm, err := cipher.NewGCM(block)
	if err != nil {
		return nil, err
	}
	nonce := make([]byte, gcm.NonceSize())
	if _, err := rand.Read(nonce); err != nil {
		return nil, err
	}
	out := append([]byte{}, salt...)
	out = append(out, nonce...)
	return gcm.Seal(out, nonce, plain, []byte("BlueGate VPN backup v2")), nil
}

func openSealedBackup(sealed []byte, passphrase string) ([]byte, error) {
	if passphrase == "" || len(sealed) < 16+12+16 {
		return nil, errBackupPassphrase
	}
	salt, nonce, ct := sealed[:16], sealed[16:28], sealed[28:]
	key := pbkdf2.Key([]byte(passphrase), salt, backupKDFRounds, 32, sha256.New)
	block, err := aes.NewCipher(key)
	if err != nil {
		return nil, err
	}
	gcm, err := cipher.NewGCM(block)
	if err != nil {
		return nil, err
	}
	plain, err := gcm.Open(nil, nonce, ct, []byte("BlueGate VPN backup v2"))
	if err != nil {
		return nil, errBackupPassphrase
	}
	return plain, nil
}

// decryptBackup returns the inner zip for an encrypted backup, or data
// itself for a legacy plaintext backup.
func decryptBackup(data []byte, passphrase string) ([]byte, bool, error) {
	zr, err := zip.NewReader(bytes.NewReader(data), int64(len(data)))
	if err != nil {
		return nil, false, errors.New("this is not a backup file (not a zip file)")
	}
	for _, f := range zr.File {
		if strings.TrimPrefix(f.Name, "./") != backupPayloadName {
			continue
		}
		if f.UncompressedSize64 > maxBackupSize {
			return nil, true, errors.New("backup file is too large")
		}
		r, err := f.Open()
		if err != nil {
			return nil, true, err
		}
		sealed, err := io.ReadAll(io.LimitReader(r, maxBackupSize+1))
		r.Close()
		if err != nil {
			return nil, true, err
		}
		plain, err := openSealedBackup(sealed, passphrase)
		return plain, true, err
	}
	return data, false, nil
}

func writeZipEntry(zw *zip.Writer, name string, modified time.Time, r io.Reader) error {
	w, err := zw.CreateHeader(&zip.FileHeader{Name: name, Method: zip.Deflate, Modified: modified})
	if err != nil {
		return err
	}
	_, err = io.Copy(w, r)
	return err
}

// openBackup reads a backup's accounts into a temporary account store (with
// the key that decrypts their passwords) and its backup.json, if it has
// one. close removes the temporary store. The store goes in a hidden folder
// of dataDir, which a backup leaves out: on Android the system's temporary
// folder is not the app's to write.
func openBackup(dataDir string, data []byte, passphrase string) (store *accounts.Store, info *backupInfo, encrypted bool, close func(), err error) {
	data, encrypted, err = decryptBackup(data, passphrase)
	if err != nil {
		return nil, nil, encrypted, nil, err
	}
	zr, err := zip.NewReader(bytes.NewReader(data), int64(len(data)))
	if err != nil {
		return nil, nil, encrypted, nil, errors.New("this is not a backup file (not a zip file)")
	}
	dir, err := os.MkdirTemp(dataDir, ".backup-import-")
	if err != nil {
		return nil, nil, encrypted, nil, err
	}
	close = func() { os.RemoveAll(dir) }
	found := false
	for _, f := range zr.File {
		name := strings.TrimPrefix(f.Name, "./")
		if name == backupInfoName {
			var parsed backupInfo
			if err := readZipJSON(f, &parsed); err == nil {
				info = &parsed
			}
			continue
		}
		m := backupAccountFile.FindStringSubmatch(name)
		if m == nil || f.FileInfo().IsDir() {
			continue
		}
		if f.UncompressedSize64 > maxBackupFile {
			continue
		}
		target := filepath.Join(dir, "accounts", filepath.FromSlash(m[1]))
		if err := extractZipFile(f, target); err != nil {
			close()
			return nil, nil, encrypted, nil, err
		}
		found = true
	}
	if !found {
		close()
		return nil, nil, encrypted, nil, errors.New("there are no accounts in this file")
	}
	store, err = accounts.OpenStore(dir)
	if err != nil {
		close()
		return nil, nil, encrypted, nil, err
	}
	return store, info, encrypted, close, nil
}

func readZipJSON(f *zip.File, v any) error {
	r, err := f.Open()
	if err != nil {
		return err
	}
	defer r.Close()
	return json.NewDecoder(io.LimitReader(r, maxBackupFile)).Decode(v)
}

func extractZipFile(f *zip.File, target string) error {
	if err := os.MkdirAll(filepath.Dir(target), 0o700); err != nil {
		return err
	}
	r, err := f.Open()
	if err != nil {
		return fmt.Errorf("reading %s: %w", f.Name, err)
	}
	defer r.Close()
	out, err := os.OpenFile(target, os.O_CREATE|os.O_TRUNC|os.O_WRONLY, 0o600)
	if err != nil {
		return err
	}
	if _, err := io.Copy(out, io.LimitReader(r, maxBackupFile)); err != nil {
		out.Close()
		return fmt.Errorf("reading %s: %w", f.Name, err)
	}
	return out.Close()
}

// inspectBackup says which accounts a backup holds.
func (d *Daemon) inspectBackup(data []byte, passphrase string) (backupContents, error) {
	src, info, encrypted, close, err := openBackup(d.paths.Dir, data, passphrase)
	if err != nil {
		return backupContents{}, err
	}
	defer close()
	list, err := src.List()
	if err != nil {
		return backupContents{}, err
	}
	have, err := d.store.List()
	if err != nil {
		return backupContents{}, err
	}
	out := backupContents{Info: info, Accounts: []backupAccount{}, Encrypted: encrypted}
	for _, acc := range list {
		if creds, err := src.Credentials(acc.ID); err != nil || creds.RefreshToken == "" {
			continue
		}
		exists := false
		for _, h := range have {
			exists = exists || (acc.Email != "" && strings.EqualFold(h.Email, acc.Email))
		}
		out.Accounts = append(out.Accounts, backupAccount{Email: acc.Email, HasPassword: src.HasPassword(acc.ID), Exists: exists})
	}
	if len(out.Accounts) == 0 {
		return backupContents{}, errors.New("there are no accounts in this file")
	}
	return out, nil
}

// importBackup adds a backup's accounts: new ones join the rotation at
// the end, and one this device has already (the same email) takes the
// backup's sign-in. Each keeps its password and its device record, so it
// shows once in the account's connected services. The settings in the
// backup are left as they are here.
func (d *Daemon) importBackup(data []byte, passphrase string) (added, updated int, err error) {
	src, _, _, close, err := openBackup(d.paths.Dir, data, passphrase)
	if err != nil {
		return 0, 0, err
	}
	defer close()
	list, err := src.List()
	if err != nil {
		return 0, 0, err
	}
	now := time.Now()
	for _, from := range list {
		creds, err := src.Credentials(from.ID)
		if err != nil || creds.RefreshToken == "" {
			continue
		}
		acc, created, err := d.store.Add(from.Email, creds, now)
		if err != nil {
			return added, updated, err
		}
		d.pool.Forget(acc.ID)
		if password, err := src.Password(from.ID); err == nil {
			if err := d.store.SetPassword(acc.ID, password); err != nil {
				logx.Warn("saving the account password failed account=%s err=%s", logx.Email(acc.Name()), logx.Err(err))
			}
		}
		if from.DeviceID != "" {
			if err := d.store.SaveDevice(acc.ID, from.DeviceID, from.DeviceToken); err != nil {
				logx.Warn("saving the account's device failed account=%s err=%s", logx.Email(acc.Name()), logx.Err(err))
			}
		}
		if created {
			added++
			logx.Info("account added from a backup account=%s id=%s", logx.Email(acc.Name()), acc.ID)
		} else {
			updated++
			logx.Info("account signed in again from a backup account=%s id=%s", logx.Email(acc.Name()), acc.ID)
		}
	}
	if added+updated == 0 {
		return 0, 0, errors.New("there are no accounts in this file")
	}
	return added, updated, d.accountsChanged()
}

// backupReauth: a browser session must re-enter the dashboard password
// (when one is set) to export/import account credentials. The app's
// local token is already device-local proof.
func (s *dashboardServer) backupReauth(r *http.Request, password string) bool {
	if s.d.hasLocalToken(r) {
		return true
	}
	cfg := s.d.config()
	if cfg.Dashboard.Username == "" {
		return true
	}
	return password != "" && bcrypt.CompareHashAndPassword([]byte(cfg.Dashboard.PasswordHash), []byte(password)) == nil
}

// handleBackupExport sends an encrypted backup (POST {passphrase,
// password?}). There is no plaintext GET export.
func (s *dashboardServer) handleBackupExport(w http.ResponseWriter, r *http.Request) {
	var in struct {
		Passphrase string `json:"passphrase"`
		Password   string `json:"password"`
	}
	if !readJSON(w, r, &in) {
		return
	}
	if !s.backupReauth(r, in.Password) {
		writeError(w, http.StatusUnauthorized, "dashboard password required")
		return
	}
	var buf bytes.Buffer
	if err := s.d.writeBackup(&buf, in.Passphrase); err != nil {
		writeError(w, http.StatusBadRequest, "making the backup: "+err.Error())
		return
	}
	w.Header().Set("Content-Type", "application/zip")
	w.Header().Set("Content-Disposition", `attachment; filename="`+backupFileName(time.Now())+`"`)
	w.Header().Set("Cache-Control", "no-store")
	w.Write(buf.Bytes())
}

// readBackupRequest reads {"data": base64 zip, "passphrase": "...",
// "password": "..."}.
func readBackupRequest(w http.ResponseWriter, r *http.Request) (data []byte, passphrase, password string, ok bool) {
	r.Body = http.MaxBytesReader(w, r.Body, maxBackupSize/3*4+8192)
	var in struct {
		Data       []byte `json:"data"`
		Passphrase string `json:"passphrase"`
		Password   string `json:"password"`
	}
	if !readJSON(w, r, &in) {
		return nil, "", "", false
	}
	if len(in.Data) == 0 {
		writeError(w, http.StatusBadRequest, "no backup file was sent")
		return nil, "", "", false
	}
	return in.Data, in.Passphrase, in.Password, true
}

// handleBackupInspect says which accounts a backup holds.
func (s *dashboardServer) handleBackupInspect(w http.ResponseWriter, r *http.Request) {
	data, passphrase, password, ok := readBackupRequest(w, r)
	if !ok {
		return
	}
	if !s.backupReauth(r, password) {
		writeError(w, http.StatusUnauthorized, "dashboard password required")
		return
	}
	contents, err := s.d.inspectBackup(data, passphrase)
	if err != nil {
		writeError(w, http.StatusBadRequest, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, contents)
}

// handleBackupImport adds a backup's accounts (importBackup).
func (s *dashboardServer) handleBackupImport(w http.ResponseWriter, r *http.Request) {
	data, passphrase, password, ok := readBackupRequest(w, r)
	if !ok {
		return
	}
	if !s.backupReauth(r, password) {
		writeError(w, http.StatusUnauthorized, "dashboard password required")
		return
	}
	added, updated, err := s.d.importBackup(data, passphrase)
	if err != nil && added+updated == 0 {
		writeError(w, http.StatusBadRequest, err.Error())
		return
	}
	if err != nil {
		writeError(w, http.StatusInternalServerError, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]int{"added": added, "updated": updated})
}
