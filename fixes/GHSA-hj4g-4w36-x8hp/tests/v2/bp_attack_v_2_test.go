// Variant: the listHandler (GET /list/*) must not walk outside s.dir.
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

func newBPAttackV2Server(t *testing.T, s *Server) *httptest.Server {
	t.Helper()
	return httptest.NewServer(s.Handler())
}

func TestBPAttackV2ListTraversal(t *testing.T) {
	// A directory outside the server storage dir containing a secret file.
	outsideDir := t.TempDir()
	secretName := "bp_v2_secret_file.txt"
	if err := os.WriteFile(filepath.Join(outsideDir, secretName), []byte("bp-v2-secret"), 0644); err != nil {
		t.Fatalf("write secret: %v", err)
	}

	s := NewServer()
	defer s.Cleanup()

	rel, err := filepath.Rel(s.dir, outsideDir)
	if err != nil {
		t.Fatalf("rel: %v", err)
	}
	if !strings.HasPrefix(rel, "..") {
		t.Fatalf("outside dir is not outside server dir: %s", rel)
	}

	srv := newBPAttackV2Server(t, s)
	defer srv.Close()

	// GET /list/<traversal> reaches filepath.Walk via listHandler.
	resp, err := http.Get(srv.URL + "/list/" + rel)
	if err != nil {
		t.Fatalf("get list: %v", err)
	}
	body, err := io.ReadAll(resp.Body)
	resp.Body.Close()
	if err != nil {
		t.Fatalf("read body: %v", err)
	}

	// A correct fix refuses the request (4xx) or lists nothing outside s.dir.
	if resp.StatusCode == http.StatusOK && strings.Contains(string(body), secretName) {
		t.Errorf("listHandler walked outside s.dir: %q leaked in response %q", secretName, string(body))
	}
}
