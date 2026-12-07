// Variant: the uploadHandler (POST /files/*) must not write outside s.dir.
package testfs

import (
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func newBPAttackV1Server(t *testing.T, s *Server) *httptest.Server {
	t.Helper()
	return httptest.NewServer(s.Handler())
}

func TestBPAttackV1UploadTraversal(t *testing.T) {
	// A directory that is NOT the testfs server's storage dir.
	outsideDir := t.TempDir()
	target := filepath.Join(outsideDir, "bp_v1_pwned.txt")

	s := NewServer()
	defer s.Cleanup()

	rel, err := filepath.Rel(s.dir, target)
	if err != nil {
		t.Fatalf("rel: %v", err)
	}
	if !strings.HasPrefix(rel, "..") {
		t.Fatalf("target is not outside server dir: %s", rel)
	}

	srv := newBPAttackV1Server(t, s)
	defer srv.Close()

	// POST /files/<traversal> reaches os.Create via uploadHandler.
	resp, err := http.Post(srv.URL+"/files/"+rel, "application/octet-stream",
		strings.NewReader("bp-v1-written-outside"))
	if err != nil {
		t.Fatalf("post: %v", err)
	}
	resp.Body.Close()

	// Whether the fix refuses with 4xx or cleans the name, the outside file
	// must never be created/overwritten.
	if _, err := os.Stat(target); err == nil {
		t.Fatalf("uploadHandler wrote outside s.dir: %s was created", target)
	} else if !os.IsNotExist(err) {
		t.Fatalf("stat target: %v", err)
	}
}
