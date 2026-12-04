#!/usr/bin/env bash
set -euo pipefail

tools_dir=$(mktemp -d)
trap 'rm -rf "$tools_dir"' EXIT

install_tool() {
  local url=$1 checksum=$2 name=$3
  curl --fail --silent --show-error --location --retry 3 "$url" -o "$tools_dir/$name.tgz"
  echo "$checksum  $tools_dir/$name.tgz" | sha256sum --check
  tar -xzf "$tools_dir/$name.tgz" -C "$tools_dir" "$name"
}

install_tool https://github.com/rhysd/actionlint/releases/download/v1.7.12/actionlint_1.7.12_linux_amd64.tar.gz \
  8aca8db96f1b94770f1b0d72b6dddcb1ebb8123cb3712530b08cc387b349a3d8 actionlint
install_tool https://github.com/gitleaks/gitleaks/releases/download/v8.30.1/gitleaks_8.30.1_linux_x64.tar.gz \
  551f6fc83ea457d62a0d98237cbad105af8d557003051f41f3e7ca7b3f2470eb gitleaks

"$tools_dir/actionlint"
"$tools_dir/gitleaks" git --log-opts=--all --redact --no-banner .
