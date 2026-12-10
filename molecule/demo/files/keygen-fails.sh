#!/bin/sh
# Stands in for a keygen run that prints its keys and then fails, for the
# secret check in verify/secret.yml. Takes keygen's --label and --oid, prints
# keygen's output with a fixed fake secret key, made only for that check, and
# exits 1. The fake is c0ffee06 repeated 644 times and c0 for the edge's
# label, and c0ffee07 in place of c0ffee06 for any other label.
set -eu

label=
while [ "$#" -gt 0 ]; do
  case "$1" in
  --label)
    label=$2
    shift 2
    ;;
  --oid)
    shift 2
    ;;
  *)
    printf 'keygen-fails.sh: unknown argument %s\n' "$1" >&2
    exit 2
    ;;
  esac
done

word=c0ffee07
if [ "$label" = edge ]; then
  word=c0ffee06
fi
secret_key=
i=0
while [ "$i" -lt 644 ]; do
  secret_key=$secret_key$word
  i=$((i + 1))
done
secret_key=${secret_key}c0

printf '── %s ──\n' "$label"
printf 'ID=%s\n' "$(printf '1d%.0s' $(seq 32))"
printf 'SECRET_KEY=%s\n' "$secret_key"
printf 'PUBLIC_KEY=%s\n' "$(printf '9b%.0s' $(seq 68))"
printf '# %s_SECRET_KEY=%s\n' "$label" "$secret_key"
printf 'keygen-fails.sh: failing after printing the keys, as the check needs\n' >&2
exit 1
