#!/usr/bin/env bash
# Install a pre-commit hook that runs the identifier check before every commit.
cd "$(dirname "${BASH_SOURCE[0]}")/.."
cat > .git/hooks/pre-commit <<'HOOK'
#!/usr/bin/env bash
exec "$(git rev-parse --show-toplevel)/tools/check_identifiers.sh"
HOOK
chmod +x .git/hooks/pre-commit
echo "pre-commit hook installed"
