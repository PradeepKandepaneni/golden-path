// Command golden-path is a deliberately tiny HTTP service. It exists only to be
// *cargo* for the platform: the interesting part of this repo is the pipeline that
// tests, packages, scans, and ships this service, not the service itself.
package main

import (
	"encoding/json"
	"log"
	"net/http"
	"os"
	"time"
)

// version is overridden at build time via -ldflags "-X main.version=...".
// In CI we set it to the git SHA so a running pod can report exactly what shipped.
var version = "dev"

func main() {
	mux := http.NewServeMux()
	mux.HandleFunc("/", rootHandler)
	mux.HandleFunc("/healthz", healthHandler) // liveness + readiness probe target

	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}

	srv := &http.Server{
		Addr:              ":" + port,
		Handler:           mux,
		ReadHeaderTimeout: 5 * time.Second, // basic slowloris protection
	}

	log.Printf("golden-path %s listening on :%s", version, port)
	if err := srv.ListenAndServe(); err != nil && err != http.ErrServerClosed {
		log.Fatalf("server error: %v", err)
	}
}

func rootHandler(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/json")
	_ = json.NewEncoder(w).Encode(map[string]string{
		"message": "hello from the golden path",
		"version": version,
	})
}

func healthHandler(w http.ResponseWriter, r *http.Request) {
	w.WriteHeader(http.StatusOK)
	_, _ = w.Write([]byte("ok"))
}
