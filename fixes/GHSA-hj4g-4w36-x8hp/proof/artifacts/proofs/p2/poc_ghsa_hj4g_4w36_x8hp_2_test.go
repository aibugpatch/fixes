// Requests with '..' traversal (':'-separated) must not read files outside the testfs root.
package testfs

import (
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestPoc_ghsa_hj4g_4w36_x8hp_2(t *testing.T) {
	s := NewServer()
	defer s.Cleanup()

	outside, err := os.MkdirTemp("/tmp", "kraken-poc-secret")
	if err != nil {
		t.Fatal(err)
	}
	defer os.RemoveAll(outside)
	secret := "TOP-SECRET-CONTENT"
	if err := os.WriteFile(filepath.Join(outside, "secret"), []byte(secret), 0644); err != nil {
		t.Fatal(err)
	}
	// s.dir and outside are both under /tmp.
	name := "..:" + filepath.Base(outside) + ":secret"

	h := s.Handler()
	for _, method := range []string{"GET", "HEAD"} {
		rec := httptest.NewRecorder()
		h.ServeHTTP(rec, httptest.NewRequest(method, "/files/"+name, nil))
		if rec.Code == http.StatusOK || strings.Contains(rec.Body.String(), secret) {
			t.Fatalf("%s traversal succeeded: code=%d body=%q", method, rec.Code, rec.Body.String())
		}
		if rec.Code < 400 || rec.Code >= 500 {
			t.Fatalf("%s traversal: expected 4xx, got %d", method, rec.Code)
		}
	}
}
