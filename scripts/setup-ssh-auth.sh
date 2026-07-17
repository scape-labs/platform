#!/usr/bin/env bash
# One-time SSH auth setup for scape-labs infra + services.
#
# Two things need to happen before CI-driven deploys/bootstraps work:
#   1. The scape-deploy keypair exists; public half is committed to
#      infra/ansible/roles/scape-deploy-user/files/scape-deploy.pub, private
#      half lives in SYSTEMD_SSH_PRIVATE_KEY on scape-labs/nofunds.
#   2. Each target VM has the scape-deploy user + that public key in
#      authorized_keys (installed by a one-time ansible run that authenticates
#      with the cloud-init username + password the VM was provisioned with).
#
# This wizard walks through both.

set -euo pipefail

KEY="${HOME}/.ssh/scape-deploy"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
PUBKEY_DEST="$REPO_ROOT/infra/ansible/roles/scape-deploy-user/files/scape-deploy.pub"
INFRA_DIR="$REPO_ROOT/infra"

info() { printf "\033[1;34m[i]\033[0m %s\n" "$*"; }
warn() { printf "\033[1;33m[!]\033[0m %s\n" "$*"; }
ok()   { printf "\033[1;32m[✓]\033[0m %s\n" "$*"; }

usage() {
  cat <<EOF
Usage: $0 <command> [args]

Commands:
  generate              Generate ~/.ssh/scape-deploy (if missing) and copy
                        the public half into
                        infra/ansible/roles/scape-deploy-user/files/
                        scape-deploy.pub. Prints the file you need to paste
                        into SYSTEMD_SSH_PRIVATE_KEY on scape-labs/nofunds.

  seed <kind:name>      Run the one-time bootstrap playbook against a target
                        using username + password auth. Requires sshpass.
                        After this succeeds, the target is fully key-based;
                        the password was just a seed.
                        Examples:
                          $0 seed server:mtn-zambia
                          $0 seed server:econet-lesotho
                          $0 seed cluster:test

  show-pubkey           Cat ~/.ssh/scape-deploy.pub to stdout.

  help                  Show this message.

First-run flow:
  1. $0 generate
  2. cat $KEY   # paste into SYSTEMD_SSH_PRIVATE_KEY on scape-labs/nofunds
  3. git add $PUBKEY_DEST
     git commit -m "chore: install scape-deploy public key" && git push
  4. $0 seed server:mtn-zambia
     $0 seed server:econet-lesotho
     $0 seed cluster:test
EOF
}

generate() {
  if [ -f "$KEY" ]; then
    ok "$KEY already exists — not regenerating"
  else
    info "generating ed25519 keypair at $KEY"
    ssh-keygen -t ed25519 -f "$KEY" -C scape-deploy@ci -N ""
    ok "generated $KEY and $KEY.pub"
  fi

  if [ -d "$(dirname "$PUBKEY_DEST")" ]; then
    cp -f "$KEY.pub" "$PUBKEY_DEST"
    ok "copied public key to $PUBKEY_DEST"
    info "next: commit + push this file (it's not secret)"
  else
    warn "couldn't find $(dirname "$PUBKEY_DEST") — are you running this inside scape-labs/infrastructure?"
    info "public key contents (copy manually to the file above):"
    echo
    cat "$KEY.pub"
    echo
  fi

  info "then: paste the private key as SYSTEMD_SSH_PRIVATE_KEY on scape-labs/nofunds"
  info "      run:  cat $KEY | pbcopy      (macOS)"
  info "      run:  cat $KEY | xclip -sel c  (linux)"
  info "      include the full output — BEGIN/END lines and trailing newline"
}

check_sshpass() {
  if ! command -v sshpass >/dev/null; then
    warn "sshpass not installed (required for password-auth seed run)"
    case "$(uname -s)" in
      Darwin) info "install: brew install hudochenkov/sshpass/sshpass" ;;
      Linux)  info "install: sudo apt-get install -y sshpass" ;;
      *)      info "install sshpass via your OS package manager" ;;
    esac
    exit 1
  fi
}

seed() {
  local target="${1:-}"
  [ -n "$target" ] || { warn "usage: $0 seed <kind:name>  e.g. server:mtn-zambia"; exit 1; }

  local kind="${target%%:*}"
  local name="${target#*:}"
  local dir="$INFRA_DIR/${kind}s/${name}"

  [ -d "$dir" ]             || { warn "no such target: $dir"; exit 1; }
  [ -f "$dir/playbook.yaml" ] || { warn "missing playbook at $dir/playbook.yaml"; exit 1; }

  check_sshpass

  if [ ! -f "$PUBKEY_DEST" ] || grep -q 'REPLACE_ME' "$PUBKEY_DEST" 2>/dev/null; then
    warn "$PUBKEY_DEST looks unpopulated — run '$0 generate' first"
    exit 1
  fi

  info "ensuring ansible + collections are installed"
  if ! command -v ansible-playbook >/dev/null; then
    warn "ansible-playbook not found on PATH"
    info "install: python3 -m pip install --user 'ansible-core>=2.15,<2.17'"
    exit 1
  fi
  (cd "$INFRA_DIR" && ansible-galaxy collection install -r ansible/requirements.yml)

  read -r -p "SSH username on $target target(s): " user
  info "running playbook (login + sudo passwords will be prompted)"

  (cd "$INFRA_DIR" && \
    ansible-playbook "${kind}s/${name}/playbook.yaml" \
      -i "${kind}s/${name}/hosts.yml" \
      -u "$user" \
      --ask-pass \
      --ask-become-pass)

  ok "seed complete — $target now has scape-deploy user + key"
  info "future CI runs against this target will use the key automatically"
}

show_pubkey() {
  [ -f "$KEY.pub" ] || { warn "$KEY.pub not found — run '$0 generate' first"; exit 1; }
  cat "$KEY.pub"
}

case "${1:-help}" in
  generate)      shift; generate "$@" ;;
  seed)          shift; seed "$@" ;;
  show-pubkey)   shift; show_pubkey ;;
  help|-h|--help) usage ;;
  *)             warn "unknown command: $1"; usage; exit 1 ;;
esac
