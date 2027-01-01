#!/usr/bin/env zsh
# Run with zsh -f tests/security.zsh. All external connections are stubbed.
emulate -R zsh
setopt errexit pipefail
source "${0:A:h:h}/security.zsh"
tmp=$(mktemp -d)
trap 'command rm -rf -- "$tmp"' EXIT
export TEST_DIR=$tmp
cat > "$tmp/curl" <<'STUB'
#!/bin/sh
printf '%b' "$RESPONSE"
STUB
cat > "$tmp/dig" <<'STUB'
#!/bin/sh
printf ';; ->>HEADER<<- opcode: QUERY, status: %s, id: 1\n' "$DNS_STATUS"
STUB
cat > "$tmp/openssl" <<'STUB'
#!/bin/sh
if [ "$1" = x509 ]; then cat >/dev/null; exit 0; fi
echo "$*" > "$TEST_DIR/args"
echo '-----BEGIN CERTIFICATE-----'
echo '-----END CERTIFICATE-----'
echo "Verify return code: ${VERIFY:-0}"
exit "${TLS_RC:-0}"
STUB
cat > "$tmp/lsof" <<'STUB'
#!/bin/sh
case "$*" in *-iUDP*) echo 'app UDP *:53'; echo 'app UDP local->remote';; esac
STUB
chmod +x "$tmp"/*
path=("$tmp" $path)
integer checks=0
check() {
  local expected=$1 pattern=$2 output
  local -i rc=0
  shift 2
  output=$("$@" 2>&1) || rc=$?
  if [[ $rc != $expected || $output != *"$pattern"* ]]; then
    print -u2 -r -- "Failed $1: expected $expected and '$pattern', got $rc and '$output'"
    exit 1
  fi
  (( ++checks ))
}

check 0 'https://example.org' _security_normalize_url example.org
check 0 'https://[::1]:8443/' _security_normalize_url 'https://[::1]:8443/'
for url in 'https://?q=1' 'https://example.org:bad' 'https://user:pass@example.org/' 'https://example.org:65536'; do
  check 1 '' _security_normalize_url "$url"
done

export RESPONSE='HTTP/1.1 200 OK\r\nSet-Cookie: sid=abc;Secure;HttpOnly;SameSite=Lax\r\n'
check 0 'Secure, HttpOnly, SameSite present' http-security-headers example.org
RESPONSE='HTTP/2 200\r\nSet-Cookie: secure_id=1; HttpOnly; SameSite=Lax\r\n'
check 0 'missing: Secure' http-security-headers example.org
RESPONSE='<html>Time: 12</html>'
check 1 'Contact' security-txt example.org
RESPONSE='Contact: mailto:test@example.org\nExpires: 2099-01-01T00:00:00Z'
check 0 'mailto:test@example.org' security-txt example.org
RESPONSE='Contact: mailto:test@example.org\nExpires: 2020-01-01T00:00:00Z'
check 1 '(expired)' security-txt example.org
RESPONSE='Contact: mailto:test@example.org\nExpires: nonsense'
check 1 'Expires' security-txt example.org

check 0 'Signature not verified' jwt-inspect <<< 'eyJhbGciOiJub25lIn0.eyJzdWIiOiIxMjMifQ.'
check 1 'numeric timestamp' jwt-inspect eyJhbGciOiJIUzI1NiJ9.eyJleHAiOnRydWV9.
check 0 'unsigned token' jwt-inspect 'Bearer eyJhbGciOiJub25lIn0.eyJzdWIiOiIxMjMifQ.'

export DNS_STATUS=SERVFAIL
check 3 SERVFAIL dns-records example.org A
DNS_STATUS=NXDOMAIN
check 1 NXDOMAIN dns-records example.org A
check 2 invalid dns-records example.org '!'

export TLS_RC=7
check 7 'failed' tls-info example.org
TLS_RC=0
export VERIFY=18
check 1 'failed' tls-info example.org
VERIFY=0
check 0 'Verified' tls-info example.org
grep -q -- '-verify_hostname example.org' "$tmp/args"
check 0 'Verified' tls-info '2001:db8::1'
grep -Fq -- '-connect [2001:db8::1]:443' "$tmp/args"
grep -Fq -- '-verify_ip 2001:db8::1' "$tmp/args"

ln -s "$commands[awk]" "$tmp/awk"
(
  path=("$tmp")
  rehash
  [[ $(local-listeners) == 'app UDP *:53' ]]
)
print "Passed $checks checks plus TLS argument and UDP fallback assertions."
