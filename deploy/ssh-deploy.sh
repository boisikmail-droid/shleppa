#!/usr/bin/env bash
set -euo pipefail
umask 077

if [[ ${SSH_ORIGINAL_COMMAND:-} != deploy ]]; then
  echo 'Only the deploy command is available to this SSH key' >&2
  exit 1
fi

cd /opt/hat
exec 9>/run/lock/shleppa-deploy.lock
flock 9

git fetch --no-tags origin refs/heads/main
git merge --ff-only FETCH_HEAD
exec bash deploy/deploy.sh
