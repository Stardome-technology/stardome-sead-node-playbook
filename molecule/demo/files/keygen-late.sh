#!/bin/sh
# Stands in for a keygen run that is still running when the role stops waiting
# for it, for the secret check in verify/secret.yml. Takes a marker file's
# path, then keygen's --label and --oid. Waits until the marker exists, which
# the check creates only after the create has ended, then runs
# files/keygen-fails.sh with keygen's arguments, so it prints the same fixed
# fake secret keys and exits 1. A role that waits for each run to end before
# deleting its result never sees this one print: async ends it by its timeout
# first.
set -eu

marker=$1
shift
while [ ! -e "$marker" ]; do
  sleep 1
done
exec sh "$(dirname "$0")/keygen-fails.sh" "$@"
