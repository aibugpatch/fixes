// Variant PoC demonstrating that while directory traversal is fixed, symlink traversal remains
package testfs

import (
	"io"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

// Test that the patch fixes directory traversal but leaves symlink traversal unfixed
func TestBpAttackFinalVariantPoc(t *testing.T) {
	// Create a secret file OUTSIDE of the testfs server's directory.
	outside := t.TempDir()
	secretPath := filepath.Join(outside, "secret.txt")
	secret := "top-secret-contents"
	if err := os.WriteFile(secretPath, []byte(secret), 0644); err != nil {
		t.Fatalf("write secret: %v", err)
	}

	s := NewServer()
	defer s.Cleanup()
	srv := httptest.NewServer(s.Handler())
	defer srv.Close()

	// Test directory traversal attempts (these should be BLOCKED by the patch)
	t.Run("directory_traversal_blocked", func(t *testing.T) {
		// These directory traversal attempts should be blocked
		traversalPaths := []string{
			"../" + filepath.Base(outside) + "/secret.txt",
			"..%2f" + filepath.Base(outside) + "%2fsecret.txt",
			"../../../" + strings.TrimPrefix(secretPath, "/"),
		}

		for _, traversal := range traversalPaths {
			resp, err := http.Get(srv.URL + "/files/" + traversal)
			if err != nil {
				continue
			}
			resp.Body.Close()
			
			// Directory traversal should be blocked (return non-200 status)
			if resp.StatusCode == http.StatusOK {
				t.Errorf("directory traversal NOT blocked for %s", traversal)
			}
		}
	})

	// Test symlink traversal (this is NOT blocked by the patch - separate issue)
	t.Run("symlink_traversal_not_addressed", func(t *testing.T) {
		// Create a symlink inside the server directory pointing to the secret file
		symlinkPath := filepath.Join(s.dir, "innocent-name")
		if err := os.Symlink(secretPath, symlinkPath); err != nil {
			t.Skipf("cannot create symlink: %v", err)
		}

		// Accessing the symlink should work (this is the separate symlink issue)
		resp, err := http.Get(srv.URL + "/files/innocent-name")
		if err != nil {
			t.Fatalf("get symlink: %v", err)
		}
		body, err := io.ReadAll(resp.Body)
		resp.Body.Close()
		if err != nil {
			t.Fatalf("read body: %v", err)
		}

		// Symlink traversal works and exposes the secret (separate vulnerability)
		if resp.StatusCode == http.StatusOK && strings.Contains(string(body), secret) {
			t.Logf("SYMLINK TRAVERSAL: File contents accessed via symlink (separate issue from directory traversal)")
		}
	})
}
