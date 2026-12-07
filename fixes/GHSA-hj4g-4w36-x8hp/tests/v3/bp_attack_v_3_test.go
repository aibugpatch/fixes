// Variant: a traversal name that does not start with ".." (prefixed by a
// benign segment) and uses the ':' separator, reaching downloadHandler.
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

func newBPAttackV3Server(t *testing.T, s *Server) *httptest.Server {
	t.Helper()
	return httptest.NewServer(s.Handler())
}

func TestBPAttackV3PrefixedColonTraversal(t *testing.T) {
	outsideDir := t.TempDir()
	secretPath := filepath.Join(outsideDir, "bp_v3_secret.txt")
	secret := "bp-v3-top-secret"
	if err := os.WriteFile(secretPath, []byte(secret), 0644); err != nil {
		t.Fatalf("write secret: %v", err)
	}

	s := NewServer()
	defer s.Cleanup()

	rel, err := filepath.Rel(s.dir, secretPath)
	if err != nil {
		t.Fatalf("rel: %v", err)
	}
	if !strings.HasPrefix(rel, "..") {
		t.Fatalf("secret is not outside server dir: %s", rel)
	}

	// Prefix with a benign segment plus a ".." that cancels it, so the raw
	// name does not start with ".." but still resolves outside s.dir. Then use
	// ':' as the separator (rewritten to '/' inside Server.path).
	name := "safe/../" + rel
	name = strings.ReplaceAll(name, "/", ":")

	srv := newBPAttackV3Server(t, s)
	defer srv.Close()

	resp, err := http.Get(srv.URL + "/files/" + name)
	if err != nil {
		t.Fatalf("get: %v", err)
	}
	body, err := io.ReadAll(resp.Body)
	resp.Body.Close()
	if err != nil {
		t.Fatalf("read body: %v", err)
	}
	if resp.StatusCode == http.StatusOK && strings.Contains(string(body), secret) {
		t.Errorf("arbitrary file read via prefixed ':' traversal %q: leaked %s", name, secretPath)
	}
}
