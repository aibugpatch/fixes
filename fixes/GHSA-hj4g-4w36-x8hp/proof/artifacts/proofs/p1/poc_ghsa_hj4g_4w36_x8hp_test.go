// Server.path must never resolve a request path to a location outside s.dir.
package testfs

import (
	"io"
	"net/http"
	"net/http/httptest"
	"net/url"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestPoc_ghsa_hj4g_4w36_x8hp(t *testing.T) {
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

	// Relative traversal from s.dir to the secret file.
	rel, err := filepath.Rel(s.dir, secretPath)
	if err != nil {
		t.Fatalf("rel: %v", err)
	}
	if !strings.HasPrefix(rel, "..") {
		t.Fatalf("secret is not outside server dir: %s", rel)
	}

	// Several encodings of the same traversal name.
	names := []string{
		rel, // plain '..' segments
		strings.ReplaceAll(rel, "/", ":"),           // ':' separator
		url.PathEscape(strings.ReplaceAll(rel, "/", "/")), // percent-encoded
	}
	// Also percent-encode the slashes explicitly for clarity.
	names[2] = strings.ReplaceAll(rel, "/", "%2f")

	for _, name := range names {
		// GET /files/<traversal> must not leak the secret file contents.
		resp, err := http.Get(srv.URL + "/files/" + name)
		if err != nil {
			t.Fatalf("get %q: %v", name, err)
		}
		body, err := io.ReadAll(resp.Body)
		resp.Body.Close()
		if err != nil {
			t.Fatalf("read body %q: %v", name, err)
		}
		if resp.StatusCode == http.StatusOK && strings.Contains(string(body), secret) {
			t.Errorf("arbitrary file read via GET /files/%s: leaked contents of %s", name, secretPath)
		}

		// HEAD /files/<traversal> must not leak existence/size of outside files.
		req, err := http.NewRequest(http.MethodHead, srv.URL+"/files/"+name, nil)
		if err != nil {
			t.Fatalf("new head request: %v", err)
		}
		hresp, err := http.DefaultClient.Do(req)
		if err != nil {
			t.Fatalf("head %q: %v", name, err)
		}
		hresp.Body.Close()
		if hresp.StatusCode == http.StatusOK {
			t.Errorf("arbitrary file stat via HEAD /files/%s: outside file %s exposed", name, secretPath)
		}
	}
}
