package main

import (
	"crypto/sha256"
	"flag"
	"fmt"
	"io"
	"os"

	"github.com/sigstore/sigstore-go/pkg/bundle"
	"github.com/sigstore/sigstore-go/pkg/root"
	"github.com/sigstore/sigstore-go/pkg/verify"
)

func main() {
	if err := run(); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}

func run() error {
	bundlePath := flag.String("bundle", "", "Sigstore bundle JSON path")
	artifactPath := flag.String("artifact", "", "artifact file whose SHA-256 must match the bundle")
	identityRegex := flag.String("identity-regex", "", "expected GitHub Actions certificate identity regex")
	flag.Parse()
	if *bundlePath == "" || *artifactPath == "" || *identityRegex == "" {
		return fmt.Errorf("bundle, artifact and identity-regex are required")
	}

	artifact, err := os.Open(*artifactPath)
	if err != nil {
		return fmt.Errorf("open artifact: %w", err)
	}
	defer artifact.Close()

	hash := sha256.New()
	if _, err := io.Copy(hash, artifact); err != nil {
		return fmt.Errorf("hash artifact: %w", err)
	}
	digest := hash.Sum(nil)

	signedBundle, err := bundle.LoadJSONFromPath(*bundlePath)
	if err != nil {
		return fmt.Errorf("load Sigstore bundle: %w", err)
	}

	trustedMaterial, err := root.FetchTrustedRoot()
	if err != nil {
		return fmt.Errorf("load Sigstore trusted root: %w", err)
	}
	verifier, err := verify.NewVerifier(
		trustedMaterial,
		verify.WithSignedCertificateTimestamps(1),
		verify.WithTransparencyLog(1),
		verify.WithObserverTimestamps(1),
	)
	if err != nil {
		return fmt.Errorf("create Sigstore verifier: %w", err)
	}

	identity, err := verify.NewShortCertificateIdentity(
		"https://token.actions.githubusercontent.com", "", "", *identityRegex,
	)
	if err != nil {
		return fmt.Errorf("create signing identity policy: %w", err)
	}
	if _, err := verifier.Verify(signedBundle, verify.NewPolicy(
		verify.WithArtifactDigest("sha256", digest),
		verify.WithCertificateIdentity(identity),
	)); err != nil {
		return fmt.Errorf("Sigstore verification failed: %w", err)
	}
	return nil
}
