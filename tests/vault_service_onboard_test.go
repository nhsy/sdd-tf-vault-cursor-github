package test

import (
	"bytes"
	"encoding/json"
	"io"
	"io/fs"
	"net/http"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"

	"github.com/gruntwork-io/terratest/modules/terraform"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

const (
	defaultVaultAddr = "http://127.0.0.1:8200"
	pkiMountPath     = "pki-int"
	kvMountPath      = "secret"
	// Terraform runs are copied here so concurrent runs never share state.
	scratchDir = "../.tmp/terratest"
)

func vaultAddr() string {
	if addr := os.Getenv("VAULT_ADDR"); addr != "" {
		return addr
	}
	return defaultVaultAddr
}

func vaultToken() string {
	if token := os.Getenv("VAULT_TOKEN"); token != "" {
		return token
	}
	if token := os.Getenv("VAULT_DEV_ROOT_TOKEN_ID"); token != "" {
		return token
	}
	return "root"
}

// vaultAPI calls the Vault HTTP API directly so assertions do not depend on the
// vault CLI being installed.
func vaultAPI(t *testing.T, method, path, token string, payload map[string]interface{}) (int, map[string]interface{}) {
	t.Helper()

	var body io.Reader
	if payload != nil {
		encoded, err := json.Marshal(payload)
		require.NoError(t, err)
		body = bytes.NewReader(encoded)
	}

	req, err := http.NewRequest(method, vaultAddr()+path, body)
	require.NoError(t, err)
	req.Header.Set("X-Vault-Token", token)

	client := &http.Client{Timeout: 30 * time.Second}
	resp, err := client.Do(req)
	require.NoError(t, err)
	defer resp.Body.Close()

	raw, err := io.ReadAll(resp.Body)
	require.NoError(t, err)

	decoded := map[string]interface{}{}
	if len(raw) > 0 {
		_ = json.Unmarshal(raw, &decoded)
	}
	return resp.StatusCode, decoded
}

func vaultReachable() bool {
	client := &http.Client{Timeout: 5 * time.Second}
	resp, err := client.Get(vaultAddr() + "/v1/sys/health")
	if err != nil {
		return false
	}
	defer resp.Body.Close()
	return resp.StatusCode < 500
}

// skipUnlessPlatformReady skips with an actionable message instead of failing
// deep inside terraform apply when the platform layer has not been applied.
func skipUnlessPlatformReady(t *testing.T) {
	t.Helper()

	if os.Getenv("SKIP_VAULT_TESTS") == "true" {
		t.Skip("SKIP_VAULT_TESTS=true")
	}
	if !vaultReachable() {
		t.Skipf("Vault not reachable at %s; run 'task up' first", vaultAddr())
	}

	status, body := vaultAPI(t, "GET", "/v1/sys/mounts", vaultToken(), nil)
	require.Equal(t, http.StatusOK, status, "could not list Vault mounts: %v", body)

	mounts := body
	if data, ok := body["data"].(map[string]interface{}); ok {
		mounts = data
	}
	if _, ok := mounts[pkiMountPath+"/"]; !ok {
		t.Skipf("%s mount not found; run 'task up' to apply the platform layer", pkiMountPath)
	}
}

// newRun creates an isolated working directory for one Terraform run and
// derives a unique service name from it, so concurrent runs neither share state
// nor collide on Vault object names.
func newRun(t *testing.T, prefix string) (runDir, serviceName string) {
	t.Helper()

	require.NoError(t, os.MkdirAll(scratchDir, 0o755))
	runDir, err := os.MkdirTemp(scratchDir, "run-")
	require.NoError(t, err)
	t.Cleanup(func() { _ = os.RemoveAll(runDir) })

	return runDir, prefix + "-" + strings.TrimPrefix(filepath.Base(runDir), "run-")
}

// copyModuleTree copies the module sources into dest, preserving the relative
// paths the example's `source = "../../"` and `../pki-role` rely on. Provider
// caches and state files are skipped; lock files are kept so the copy resolves
// the same provider versions.
func copyModuleTree(t *testing.T, src, dest string) {
	t.Helper()

	require.NoError(t, filepath.WalkDir(src, func(path string, entry fs.DirEntry, err error) error {
		if err != nil {
			return err
		}
		rel, err := filepath.Rel(src, path)
		if err != nil {
			return err
		}
		if entry.IsDir() {
			if entry.Name() == ".terraform" {
				return fs.SkipDir
			}
			return os.MkdirAll(filepath.Join(dest, rel), 0o755)
		}
		if strings.HasPrefix(entry.Name(), "terraform.tfstate") {
			return nil
		}
		data, err := os.ReadFile(path)
		if err != nil {
			return err
		}
		return os.WriteFile(filepath.Join(dest, rel), data, 0o644)
	}))
}

// onboardOptions copies the example module into an isolated directory and points
// it at the given service.
func onboardOptions(t *testing.T, runDir, serviceName, team string, secretPaths []string, allowedDomains []string) *terraform.Options {
	t.Helper()

	copyModuleTree(t, "../terraform/modules", runDir)

	return terraform.WithDefaultRetryableErrors(t, &terraform.Options{
		TerraformDir: filepath.Join(runDir, "vault-service-onboard", "examples", "minimal"),
		Vars: map[string]interface{}{
			"service_name":    serviceName,
			"team":            team,
			"secret_paths":    secretPaths,
			"allowed_domains": allowedDomains,
			"pki_mount_path":  pkiMountPath,
			"kv_mount_path":   kvMountPath,
		},
		// The Vault provider authenticates from the environment, so credentials
		// never reach Terraform variables or state.
		EnvVars: map[string]string{
			"VAULT_ADDR":  vaultAddr(),
			"VAULT_TOKEN": vaultToken(),
		},
		NoColor: true,
	})
}

func readPolicy(t *testing.T, name string) string {
	t.Helper()

	status, body := vaultAPI(t, "GET", "/v1/sys/policies/acl/"+name, vaultToken(), nil)
	require.Equal(t, http.StatusOK, status, "policy %q not found: %v", name, body)

	data, ok := body["data"].(map[string]interface{})
	require.True(t, ok, "unexpected policy response: %v", body)
	policy, ok := data["policy"].(string)
	require.True(t, ok, "policy document missing: %v", data)
	return policy
}

func readPKIRole(t *testing.T, name string) map[string]interface{} {
	t.Helper()

	status, body := vaultAPI(t, "GET", "/v1/"+pkiMountPath+"/roles/"+name, vaultToken(), nil)
	require.Equal(t, http.StatusOK, status, "PKI role %q not found: %v", name, body)

	data, ok := body["data"].(map[string]interface{})
	require.True(t, ok, "unexpected role response: %v", body)
	return data
}

// tokenForPolicy mints a token carrying only the service policy, so issuance
// attempts are evaluated exactly as the onboarded service would experience.
func tokenForPolicy(t *testing.T, policyName string) string {
	t.Helper()

	status, body := vaultAPI(t, "POST", "/v1/auth/token/create", vaultToken(), map[string]interface{}{
		"policies":          []string{policyName},
		"no_default_policy": true,
		"ttl":               "10m",
	})
	require.Equal(t, http.StatusOK, status, "could not mint scoped token: %v", body)

	auth, ok := body["auth"].(map[string]interface{})
	require.True(t, ok, "unexpected token response: %v", body)
	token, ok := auth["client_token"].(string)
	require.True(t, ok, "client_token missing: %v", auth)
	return token
}

func TestVaultServiceOnboardModule(t *testing.T) {
	skipUnlessPlatformReady(t)

	runDir, serviceName := newRun(t, "test-svc")
	team := "testteam"
	domain := serviceName + ".example.com"

	options := onboardOptions(t, runDir, serviceName, team, []string{"config"}, []string{domain})
	defer terraform.Destroy(t, options)
	terraform.InitAndApply(t, options)

	policyName := terraform.Output(t, options, "policy_name")
	pkiRoleName := terraform.Output(t, options, "pki_role_name")
	assert.Equal(t, team+"-"+serviceName, policyName)
	assert.Equal(t, team+"-"+serviceName, pkiRoleName)

	policy := readPolicy(t, policyName)
	assert.Contains(t, policy, kvMountPath+"/data/teams/"+team+"/"+serviceName)
	assert.Contains(t, policy, kvMountPath+"/metadata/teams/"+team+"/"+serviceName)
	assert.Contains(t, policy, pkiMountPath+"/issue/"+pkiRoleName)
	assert.Contains(t, policy, pkiMountPath+"/sign/"+pkiRoleName)
	assert.NotContains(t, policy, "teams/other-team", "policy must not reach other teams' paths")

	role := readPKIRole(t, pkiRoleName)
	assert.Equal(t, []interface{}{domain}, role["allowed_domains"])

	// Regression guard: Vault defaults these to true, which would let the role
	// issue certificates for names the request never asked for.
	assert.Equal(t, false, role["allow_localhost"], "role must not issue certs for localhost")
	assert.Equal(t, false, role["allow_ip_sans"], "role must not permit IP SANs")
	assert.Equal(t, false, role["allow_wildcard_certificates"], "role must not issue wildcards")
	assert.Equal(t, false, role["allow_any_name"], "role must not allow arbitrary names")
	assert.Equal(t, false, role["allow_subdomains"], "role must not allow subdomains")
	assert.Equal(t, false, role["client_flag"], "role must not issue client-auth certs by default")
	assert.Equal(t, true, role["server_flag"])
	assert.Equal(t, true, role["enforce_hostnames"])

	// The scaffolded KV path is readable.
	status, _ := vaultAPI(t, "GET",
		"/v1/"+kvMountPath+"/data/teams/"+team+"/"+serviceName+"/config", vaultToken(), nil)
	assert.Equal(t, http.StatusOK, status, "scaffolded secret path should exist")
}

func TestPKIRoleRejectsNamesOutsideAllowedDomains(t *testing.T) {
	skipUnlessPlatformReady(t)

	runDir, serviceName := newRun(t, "test-issue")
	team := "testteam"
	domain := serviceName + ".example.com"

	options := onboardOptions(t, runDir, serviceName, team, []string{}, []string{domain})
	defer terraform.Destroy(t, options)
	terraform.InitAndApply(t, options)

	policyName := terraform.Output(t, options, "policy_name")
	pkiRoleName := terraform.Output(t, options, "pki_role_name")
	scopedToken := tokenForPolicy(t, policyName)
	issuePath := "/v1/" + pkiMountPath + "/issue/" + pkiRoleName

	status, body := vaultAPI(t, "POST", issuePath, scopedToken, map[string]interface{}{
		"common_name": domain,
	})
	require.Equal(t, http.StatusOK, status, "issuing for the allowed domain should succeed: %v", body)

	rejected := []struct {
		name    string
		payload map[string]interface{}
	}{
		{"localhost", map[string]interface{}{"common_name": "localhost"}},
		{"localdomain", map[string]interface{}{"common_name": "localdomain"}},
		{"unrelated domain", map[string]interface{}{"common_name": "evil.example.com"}},
		{"subdomain", map[string]interface{}{"common_name": "sub." + domain}},
		{"wildcard", map[string]interface{}{"common_name": "*." + domain}},
		{"ip sans", map[string]interface{}{"common_name": domain, "ip_sans": "10.0.0.1"}},
	}

	for _, tc := range rejected {
		t.Run(tc.name, func(t *testing.T) {
			status, body := vaultAPI(t, "POST", issuePath, scopedToken, tc.payload)
			assert.NotEqual(t, http.StatusOK, status,
				"issuing %s must be rejected by the role: %v", tc.name, body)
		})
	}
}

func TestPKIOnlyRequestOmitsKVPolicy(t *testing.T) {
	skipUnlessPlatformReady(t)

	runDir, serviceName := newRun(t, "test-pkionly")
	team := "testteam"
	domain := serviceName + ".example.com"

	options := onboardOptions(t, runDir, serviceName, team, []string{}, []string{domain})
	defer terraform.Destroy(t, options)
	terraform.InitAndApply(t, options)

	policyName := terraform.Output(t, options, "policy_name")
	policy := readPolicy(t, policyName)

	// A PKI-only request must not pre-authorise KV paths it never asked for.
	assert.NotContains(t, policy, kvMountPath+"/data/", "PKI-only policy must not grant KV data access")
	assert.NotContains(t, policy, kvMountPath+"/metadata/", "PKI-only policy must not grant KV metadata access")
	assert.Contains(t, policy, pkiMountPath+"/issue/"+policyName)

	secretPaths := terraform.OutputList(t, options, "secret_paths")
	assert.Empty(t, secretPaths)
}
