package route

import (
	"encoding/json"
	"errors"
	"net/http"
	"net/http/httptest"
	"testing"
)

func TestGetHealth(t *testing.T) {
	response := httptest.NewRecorder()
	GET(response, httptest.NewRequest(http.MethodGet, "/api/health", nil))

	if response.Code != http.StatusOK {
		t.Fatalf("status code = %d, want %d", response.Code, http.StatusOK)
	}
	if got := response.Header().Get("Content-Type"); got != "application/json" {
		t.Fatalf("Content-Type = %q, want application/json", got)
	}
	if got := response.Header().Get("Cache-Control"); got != "no-store" {
		t.Errorf("Cache-Control = %q, want no-store", got)
	}
	var health struct {
		Status string `json:"status"`
	}
	if err := json.NewDecoder(response.Body).Decode(&health); err != nil {
		t.Fatalf("decode health response: %v", err)
	}
	if health.Status != "ok" {
		t.Errorf("status = %q, want ok", health.Status)
	}
}

type failingResponseWriter struct {
	*httptest.ResponseRecorder
	writeAttempted bool
}

func (w *failingResponseWriter) Write(_ []byte) (int, error) {
	w.writeAttempted = true
	return 0, errors.New("response write failed")
}

func TestGetHealthWhenResponseWriteFails(t *testing.T) {
	response := &failingResponseWriter{ResponseRecorder: httptest.NewRecorder()}
	GET(response, httptest.NewRequest(http.MethodGet, "/api/health", nil))

	if !response.writeAttempted {
		t.Fatal("expected the handler to write the health response")
	}
}
