# pki-role

Creates a Vault PKI secret backend role for TLS certificate issuance.

Pattern adapted from [terraform-vault-gha-cicd](https://github.com/nhsy-hcp/terraform-vault-gha-cicd) `modules/pki-role`.

## Usage

```hcl
module "server" {
  source = "../../terraform/modules/pki-role"

  backend            = "pki-int"
  name               = "platform-pki-role-helloworld"
  allowed_domains    = ["helloworld.example.com"]
  allow_bare_domains = true
  allow_subdomains   = false
}
```
