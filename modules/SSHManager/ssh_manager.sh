#!/usr/bin/env bash
# LocalGitSetup - Safe SSH Key Setup Assistant (NEVER prints or logs private keys)

lgs_list_ssh_keys() {
  local ssh_dir="${1:-$HOME/.ssh}"
  if [ ! -d "$ssh_dir" ]; then
    return 0
  fi
  find "$ssh_dir" -maxdepth 1 -type f -name '*.pub' 2>/dev/null | sort
}

lgs_ssh_wizard() {
  local root_dir="$1"
  local dry_run="${2:-0}"

  printf '\n=== SSH AUTHENTICATION ASSISTANT ===\n'
  echo "SSH uses a public/private key pair instead of HTTPS tokens. Your private key stays on this machine and is never shared."

  local existing
  existing="$(lgs_list_ssh_keys "$HOME/.ssh")"
  if [ -n "$existing" ]; then
    ui_ok "Existing public SSH keys detected:"
    printf '%s\n' "$existing" | sed 's/^/  - /'
  else
    ui_info "No existing SSH public keys found in ~/.ssh."
  fi

  echo ""
  echo "1. Generate a new Ed25519 SSH key (recommended)"
  echo "2. Display an existing PUBLIC key (.pub only)"
  echo "3. Test SSH connectivity to GitHub (ssh -T git@github.com)"
  echo "0. Return"
  printf 'Select: '
  local ch=""
  read -r ch || true

  case "$ch" in
    1)
      if ! command -v ssh-keygen >/dev/null 2>&1; then
        ui_fail "ssh-keygen not found. Install OpenSSH client first."
        return 1
      fi
      printf 'Key filename inside ~/.ssh [default: id_ed25519_github]: '
      local kname=""
      read -r kname || true
      kname="${kname:-id_ed25519_github}"
      local kpath="$HOME/.ssh/$kname"
      if [ -e "$kpath" ] || [ -e "${kpath}.pub" ]; then
        ui_fail "Key file already exists at $kpath. LocalGitSetup never overwrites existing SSH keys; choose another filename."
        return 1
      fi
      local email
      email="$(git config --global --get user.email 2>/dev/null || echo 'user@example.com')"
      ui_info "Tip: Setting a passphrase protects your private key if this device is ever compromised."
      if [ "$dry_run" -eq 1 ]; then
        ui_info "[DRY-RUN] Would run: ssh-keygen -t ed25519 -C \"$email\" -f \"$kpath\""
        return 0
      fi
      mkdir -p "$HOME/.ssh"
      chmod 700 "$HOME/.ssh"
      ssh-keygen -t ed25519 -C "$email" -f "$kpath"
      ui_ok "Generated new SSH key pair at $kpath (.pub)."
      if ui_confirm "Start ssh-agent and add this key?" "Y"; then
        eval "$(ssh-agent -s)" >/dev/null 2>&1 || true
        ssh-add "$kpath" || true
      fi
      if ui_confirm "Display your PUBLIC key (.pub) to copy to GitHub?" "Y"; then
        echo ""
        cat "${kpath}.pub"
        echo ""
        echo "Add at: https://github.com/settings/ssh/new (or run: gh ssh-key add \"${kpath}.pub\")"
      fi
      lgs_log_action "SSHKeyCreate" "${kpath}.pub" "SUCCESS" "true" "type=ed25519"
      ;;
    2)
      if [ -z "$existing" ]; then ui_warn "No .pub keys found."; return 0; fi
      printf 'Enter exact .pub filename from ~/.ssh: '
      local pubf=""
      read -r pubf || true
      case "$pubf" in
        *.pub)
          if [ -f "$HOME/.ssh/$pubf" ]; then
            cat "$HOME/.ssh/$pubf"
          else
            ui_fail "File not found: $HOME/.ssh/$pubf"
          fi
          ;;
        *)
          ui_fail "Safety block: only .pub public key files may be displayed."
          ;;
      esac
      ;;
    3)
      if [ "$dry_run" -eq 1 ]; then
        ui_info "[DRY-RUN] ssh -T git@github.com"
      else
        ssh -T git@github.com || true
      fi
      ;;
  esac
}
