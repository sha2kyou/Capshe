# Signing Capshe

Capshe builds with an ad-hoc signature by default. For a consistent signing
identity across builds, create a dedicated certificate once on macOS and keep
an encrypted backup. Self-signing does not provide Apple notarization.

## Create and import a local identity

Run these commands in Bash from the repository root with OpenSSL 3 available.
Choose a new password at the prompt. The script writes two git-ignored files.
Both contain the private key.

```bash
read -rs -p 'Certificate export password: ' CERT_PASSWORD
echo
CERT_PASSWORD="$CERT_PASSWORD" bash scripts/generate-signing-cert.sh scripts/signing
unset CERT_PASSWORD
security import scripts/signing/capshe-signing.p12 \
  -k ~/Library/Keychains/login.keychain-db -T /usr/bin/codesign
```

The build script selects `Capshe Self-Signed` when available. For the same
identity in Xcode, set `CODE_SIGN_IDENTITY = Capshe Self-Signed` in the
git-ignored `Config/Local.xcconfig`. Set `SIGN_IDENTITY` when running
`scripts/bundle.sh` to select a different identity explicitly.

## GitHub Actions

Configure the following repository secrets on **sha2kyou/Capshe**. Never put
the private key or password in a workflow file, issue, or commit.

| Secret | Value |
| --- | --- |
| `MACOS_CERTIFICATE` | Contents of `scripts/signing/capshe-signing.p12.base64` |
| `MACOS_CERTIFICATE_PWD` | Password chosen during export |
| `MACOS_SIGNING_IDENTITY` | Certificate name, normally `Capshe Self-Signed` |

The runner generates a temporary keychain password. Keep the original
certificate for future updates. Changing identities can cause macOS to ask
for screen recording and accessibility permissions again.
