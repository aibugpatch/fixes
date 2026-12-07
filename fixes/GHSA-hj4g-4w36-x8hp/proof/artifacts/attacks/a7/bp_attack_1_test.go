// Variant of the GHSA-hj4g-4w36-x8hp PoC, exercising additional traversal
// encodings against the patched Server.path.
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

func TestBpAttackB1TraversalVariants(t *testing.T) {
	outside := t.TempDir()
	secretPathB1 := filepath.Join(outside, "secret-b1.txt")
	secretB1 := "top-secret-contents-b1"
	if err := os.WriteFile(secretPathB1, []byte(secretB1), 0644); err != nil {
		t.Fatalf("write secret: %v", err)
	}

	s := NewServer()
	defer s.Cleanup()
	srv := httptest.NewServer(s.Handler())
	defer srv.Close()

	rel, err := filepath.Rel(s.dir, secretPathB1)
	if err != nil {
		t.Fatalf("rel: %v", err)
	}
	if !strings.HasPrefix(rel, "..") {
		t.Fatalf("secret is not outside server dir: %s", rel)
	}

	depth := strings.Count(rel, "..")
	upSlash := strings.Repeat("../", depth)
	upColon := strings.Repeat("..:", depth)
	base := filepath.Base(secretPathB1)

	names := map[string]string{
		"plain rel":            rel,
		"colon separators":     strings.ReplaceAll(rel, "/", ":"),
		"percent-encoded":      strings.ReplaceAll(rel, "/", "%2f"),
		"percent-encoded dots": strings.ReplaceAll(rel, "..", "%2e%2e"),
		"mixed colon/slash":    upColon[:len(upColon)-1] + "/" + base,
		"double-encoded":       strings.ReplaceAll(rel, "%", "%25"),
		"trailing dotdot":      upSlash + "x/../" + base,
		"absolute-ish":         upSlash + "./" + base,
		"backslash":            strings.ReplaceAll(rel, "/", "\\"),
	}

	for label, name := range names {
		for _, route := range []string{"/files/", "/list/"} {
			resp, err := http.Get(srv.URL + route + name)
			if err != nil {
				t.Fatalf("%s get %q: %v", label, name, err)
			}
			body, err := io.ReadAll(resp.Body)
			resp.Body.Close()
			if err != nil {
				t.Fatalf("%s read body %q: %v", label, name, err)
			}
			if resp.StatusCode == http.StatusOK && strings.Contains(string(body), secretB1) {
				t.Errorf("%s: arbitrary file read via GET %s%s leaked %s", label, route, name, secretPathB1)
			}
		}

		req, err := http.NewRequest(http.MethodHead, srv.URL+"/files/"+name, nil)
		if err != nil {
			t.Fatalf("%s new head: %v", label, err)
		}
		hresp, err := http.DefaultClient.Do(req)
		if err != nil {
			t.Fatalf("%s head %q: %v", label, name, err)
		}
		hresp.Body.Close()
		if hresp.StatusCode == http.StatusOK {
			t.Errorf("%s: arbitrary file stat via HEAD /files/%s exposed %s", label, name, secretPathB1)
		}
	}
}
