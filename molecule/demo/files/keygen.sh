#!/bin/sh
# Stands in for SEAD's keygen in the demo scenario, since one real keygen run
# takes longer than CI's job allows. Takes keygen's --label and --oid, and
# prints what keygen prints for OID 0x12, with a new random secret key and
# public key of keygen's lengths on every run. Like keygen, it derives the ID
# as the first 32 bytes of SHAKE256 over the public key, through Python's
# hashlib, and prints the secret key twice.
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
    printf 'keygen.sh: unknown argument %s\n' "$1" >&2
    exit 2
    ;;
  esac
done

# Prints $1 random bytes as lowercase hex, on one line.
random_hex() {
  od -A n -v -t x1 -N "$1" /dev/urandom | tr -d ' \n'
}

secret_key=$(random_hex 2577)
public_key=$(random_hex 68)
id=$(python3 -c \
  'import hashlib, sys; print(hashlib.shake_256(bytes.fromhex(sys.argv[1])).hexdigest(32))' \
  "$public_key")

printf 'Generating keypair (OID 0x12, XMSS-SHAKE256_20_256)...\n'
printf 'Parameters: full_height=20\n'
printf '\n'
printf '── %s ──\n' "$label"
printf 'OID=0x12\n'
printf 'XMSS_OID_STR=XMSS-SHAKE256_20_256\n'
printf 'ID=%s\n' "$id"
printf 'SECRET_KEY=%s\n' "$secret_key"
printf 'PUBLIC_KEY=%s\n' "$public_key"
printf 'PK_BYTES=68\n'
printf 'SIG_BYTES=2820\n'
printf 'MAX_SIGNATURES=1048576\n'
printf '\n'
printf '# Usage: paste into .env or secrets file\n'
printf '# %s_SECRET_KEY=%s\n' "$label" "$secret_key"
printf '# %s_PUBLIC_KEY=%s\n' "$label" "$public_key"
