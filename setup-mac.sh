#!/usr/bin/env bash
# Rebuild the lab workstation from Git. Idempotent: safe to re-run.
set -euo pipefail
cd "$(dirname "$0")"

brew bundle --file=Brewfile

# TFLint from the official GitHub release, checksum verified
if ! command -v tflint >/dev/null; then
  tmp=$(mktemp -d); cd "$tmp"
  curl -sSLO https://github.com/terraform-linters/tflint/releases/latest/download/tflint_darwin_arm64.zip
  curl -sSLO https://github.com/terraform-linters/tflint/releases/latest/download/checksums.txt
  shasum -a 256 -c checksums.txt --ignore-missing
  unzip -oq tflint_darwin_arm64.zip && mkdir -p ~/.local/bin && mv tflint ~/.local/bin/
  cd - >/dev/null
fi

# Shell settings
grep -q 'brew shellenv' ~/.zprofile 2>/dev/null || echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.zprofile
grep -q 'lab-shell' ~/.zshrc 2>/dev/null || cat >> ~/.zshrc <<'EOF'
# lab-shell
export PATH="$HOME/.local/bin:$PATH"
setopt interactivecomments EXTENDED_HISTORY INC_APPEND_HISTORY SHARE_HISTORY HIST_IGNORE_ALL_DUPS HIST_IGNORE_SPACE
HISTFILE=~/.zsh_history; HISTSIZE=1000000; SAVEHIST=1000000
[ -f ~/.lab-env ] && source ~/.lab-env
EOF

# VS Code extensions
for ext in hashicorp.terraform googlecloudtools.cloudcode bridgecrew.checkov eamodio.gitlens \
           redhat.vscode-yaml editorconfig.editorconfig github.vscode-github-actions github.vscode-pull-request-github; do
  code --install-extension "$ext" --force >/dev/null
done

# Fresh SSH key for this Mac (old key gets revoked on GitHub)
if [ ! -f ~/.ssh/id_ed25519 ]; then
  ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519 -C "$(hostname)-lab"
  ssh-add --apple-use-keychain ~/.ssh/id_ed25519
  gh auth refresh -h github.com -s admin:public_key,admin:ssh_signing_key
  gh ssh-key add ~/.ssh/id_ed25519.pub --title "$(hostname)-auth"
  gh ssh-key add ~/.ssh/id_ed25519.pub --title "$(hostname)-signing" --type signing
fi
git config --global gpg.format ssh
git config --global user.signingkey ~/.ssh/id_ed25519.pub
git config --global commit.gpgsign true

# Non-secret lab settings come from the repo variables
gh variable list --json name,value --jq '.[] | "export \(.name)=\"\(.value)\""' > ~/.lab-env

pre-commit install
gcloud auth login --update-adc
echo "Workstation ready."