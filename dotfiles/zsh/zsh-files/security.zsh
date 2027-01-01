typeset -gA _SECURITY_USAGE

_SECURITY_USAGE[dns-records]='Usage: dns-records NAME [TYPE ...]
  NAME   Domain name in ASCII or punycode (e.g. example.org)
  TYPE   Optional DNS record type(s): A, AAAA, CNAME, MX, NS, SOA, TXT, CAA,
         HTTPS, SVCB, SRV, NAPTR, SSHFP, TLSA, DS, DNSKEY
         Default: all of the above
Example: dns-records _sip._tcp.example.org SRV'

_SECURITY_USAGE[dns-reverse]='Usage: dns-reverse IP
  IP     IPv4 or IPv6 address to look up as a PTR record
Example: dns-reverse 192.0.2.15'

_SECURITY_USAGE[dns-mail]='Usage: dns-mail DOMAIN [SELECTOR]
  DOMAIN    Domain name in ASCII or punycode
  SELECTOR  Optional DKIM selector to query at SELECTOR._domainkey.DOMAIN
Example: dns-mail example.org selector1'

_SECURITY_USAGE[dns-wildcard]='Usage: dns-wildcard DOMAIN
  DOMAIN  Domain name in ASCII or punycode to probe for wildcard A/AAAA/CNAME records
Example: dns-wildcard example.org'

_SECURITY_USAGE[dns-axfr]='Usage: dns-axfr DOMAIN [NAMESERVER ...]
  DOMAIN      Domain name in ASCII or punycode
  NAMESERVER  Optional nameserver hostname or IP address; default: NS records for DOMAIN
Example: dns-axfr example.org ns1.example.org'

_SECURITY_USAGE[dns-takeover]='Usage: dns-takeover SUBDOMAIN ...
  SUBDOMAIN  One or more hostnames in ASCII or punycode to follow through CNAME records
             Reports dangling CNAMEs whose final target is NXDOMAIN or has no A/AAAA
Example: dns-takeover old.example.org staging.example.org'

_SECURITY_USAGE[subdomain-enum]='Usage: subdomain-enum DOMAIN
  DOMAIN   Domain name in ASCII or punycode
  Sources  cert-subdomains (CT logs), subfinder if installed, amass if SUBDOMAIN_ENUM_AMASS=1
  Env      SUBDOMAIN_ENUM_TIMEOUT (default 120), SUBDOMAIN_ENUM_AMASS_TIMEOUT (default 180)
Example: subdomain-enum example.org'

_SECURITY_USAGE[security-txt]='Usage: security-txt DOMAIN
  DOMAIN  Domain name in ASCII or punycode
          Fetches https://DOMAIN/.well-known/security.txt and summarizes standard fields
Example: security-txt example.org'

_SECURITY_USAGE[cors-check]='Usage: cors-check URL [ORIGIN]
  URL     Target URL: http:// or https:// URL, or a bare host (https:// is assumed)
  ORIGIN  Cross-Origin header value. Allowed values:
            null                  literal null origin
            http://HOST[:PORT]    explicit http origin
            https://HOST[:PORT]   explicit https origin
            HOST[:PORT]           bare host (https:// is assumed)
          Default: https://evil.example
Example: cors-check example.org
         cors-check example.org null
         cors-check example.org https://attacker.test:8443'

_SECURITY_USAGE[http-security-headers]='Usage: http-security-headers URL
  URL  Target URL: http:// or https:// URL, or a bare host (https:// is assumed)
Example: http-security-headers example.org'

_SECURITY_USAGE[http-methods]='Usage: http-methods URL
  URL  Target URL: http:// or https:// URL, or a bare host (https:// is assumed)
       Sends a safe OPTIONS request only; no state-changing methods are sent
Example: http-methods example.org'

_SECURITY_USAGE[url-endpoints]='Usage: url-endpoints URL [PATTERN]
  URL      Target URL: http:// or https:// URL, or a bare host (https:// is assumed)
  PATTERN  Optional extended regex (case-insensitive) used to filter resolved URLs
Example: url-endpoints example.org "api|\.js$"'

_SECURITY_USAGE[wayback-urls]='Usage: wayback-urls DOMAIN [PATTERN]
  DOMAIN   Domain name, bare host, or URL in ASCII or punycode
  PATTERN  Optional extended regex (case-insensitive) used to filter archived URLs
Example: wayback-urls example.org "\.js$"'

_SECURITY_USAGE[jwt-inspect]='Usage: jwt-inspect TOKEN
  TOKEN  Compact JWT in header.payload.signature form; an optional "Bearer " prefix is ignored
         Decodes header and payload without verifying the signature
Example: jwt-inspect eyJhbGciOiJub25lIn0.eyJzdWIiOiIxMjMifQ.'

_SECURITY_USAGE[rdap-domain]='Usage: rdap-domain DOMAIN
  DOMAIN  Domain name in ASCII or punycode to look up through rdap.org
Example: rdap-domain example.org'

_SECURITY_USAGE[file-sha256]='Usage: file-sha256 FILE [EXPECTED_SHA256]
  FILE             File to hash
  EXPECTED_SHA256  Optional 64-character hexadecimal SHA-256 digest to verify
Example: file-sha256 archive.tar.gz
         file-sha256 archive.tar.gz <64-hex-digest>'

_SECURITY_USAGE[cert-info]='Usage: cert-info PEM_FILE
  PEM_FILE  Local PEM-encoded X.509 certificate file
Example: cert-info fullchain.pem'

_SECURITY_USAGE[cert-subdomains]='Usage: cert-subdomains DOMAIN [PEM_FILE ...]
  DOMAIN    Domain name in ASCII or punycode
  PEM_FILE  Optional local PEM certificate bundle(s); omitted means query crt.sh CT logs
  Env       CERT_SUBDOMAINS_TIMEOUT (default 90 seconds)
Example: cert-subdomains example.org
         cert-subdomains example.org fullchain.pem'

_SECURITY_USAGE[tls-info]='Usage: tls-info HOST [PORT]
  HOST  Hostname, IPv4 address, or IPv6 address
  PORT  TCP port from 1 to 65535 (default: 443)
Example: tls-info example.org 443'

_SECURITY_USAGE[ip-info]='Usage: ip-info IP_OR_CIDR
  IP_OR_CIDR  IPv4 or IPv6 address, optionally with a CIDR prefix (e.g. 192.0.2.15/24)
Example: ip-info 2001:db8::/32'

_SECURITY_USAGE[local-listeners]='Usage: local-listeners
  Shows local listening TCP/UDP sockets using ss, or lsof when ss is unavailable
  Accepts no arguments.'

_SECURITY_USAGE[security-help]='Usage: security-help [FUNCTION]
  FUNCTION  Optional security function name to show detailed argument help
Example: security-help
         security-help cors-check'

_SECURITY_USAGE[recon-report]='Usage: recon-report [--fast] TARGET
  TARGET   Domain, bare host, or http(s) URL to assess
  --fast   Skip slow checks: DNS zone transfer, subdomain enumeration, Wayback URLs
  Env      RECON_MAX_LINES (default 40)
           RECON_SUBFINDER_TIMEOUT (default 60)
           RECON_CT_TIMEOUT (default 45)
           RECON_CORS_ORIGIN (default https://evil.example)
           NO_COLOR (any value disables ANSI color)
Example: recon-report example.org
         recon-report --fast https://example.org/login'

function _security_usage() {
  emulate -L zsh
  local name=$1
  if (( $+_SECURITY_USAGE[$name] )); then
    print -u2 -r -- "${_SECURITY_USAGE[$name]}"
  else
    print -u2 -r -- "Usage: $name"
  fi
}

function _security_usage_error() {
  emulate -L zsh
  local name=$1 message=${2-}
  [[ -n $message ]] && print -u2 -r -- "$name: $message"
  _security_usage "$name"
}

function _security_normalize_url() {
  emulate -L zsh
  local target=$1 normalized
  [[ -z $target || $target == *[[:space:]]* ]] && return 1
  if [[ $target == *://* ]]; then
    [[ $target == http://* || $target == https://* ]] || return 1
    normalized=$target
  else
    normalized="https://${target}"
  fi
  [[ $normalized =~ '^https?://[^/[:space:]]+' ]] || return 1
  print -r -- "$normalized"
}

function _security_normalize_origin() {
  emulate -L zsh
  local origin=$1 normalized
  [[ -z $origin || $origin == *[[:space:]]* ]] && return 1
  if [[ $origin == null ]]; then
    print -r -- null
    return 0
  fi
  if [[ $origin == *://* ]]; then
    [[ $origin == http://* || $origin == https://* ]] || return 1
    normalized=$origin
  else
    normalized="https://${origin}"
  fi
  [[ $normalized =~ '^https?://[^/?#[:space:]]+$' ]] || return 1
  print -r -- "$normalized"
}

function security-help() {
  emulate -L zsh
  if (( $# > 1 )); then
    _security_usage security-help
    return 2
  fi
  if (( $# == 1 )); then
    if (( $+_SECURITY_USAGE[$1] )); then
      print -r -- "${_SECURITY_USAGE[$1]}"
    else
      print -u2 -r -- "security-help: unknown function: $1"
      _security_usage security-help
      return 2
    fi
    return 0
  fi
  cat <<'HELP'
dns-records NAME [TYPE ...]   Show common DNS records or specific types, including TTLs
dns-reverse IP                Look up the PTR records for an IPv4 or IPv6 address
dns-mail DOMAIN [SELECTOR]    Show MX, domain TXT (including SPF), DMARC and optional DKIM
dns-wildcard DOMAIN           Detect wildcard DNS records for a domain
dns-axfr DOMAIN [NS ...]      Test authoritative nameservers for open zone transfers
dns-takeover SUBDOMAIN ...    Find dangling CNAME records with NXDOMAIN targets
subdomain-enum DOMAIN         Combine subfinder, CT logs and optional amass results
ip-info IP_OR_CIDR            Describe an address or network offline
cert-info FILE                Inspect a local PEM certificate and its SHA-256 fingerprint
cert-subdomains DOMAIN [PEM...] List subdomains from CT logs, or local certificate bundles
tls-info HOST [PORT]          Inspect the live TLS certificate and negotiated session
http-security-headers URL     Audit response security headers
http-methods URL              Show allowed HTTP methods via OPTIONS
cors-check URL [ORIGIN]       Probe CORS policy with an arbitrary origin
security-txt DOMAIN           Fetch and summarize /.well-known/security.txt
url-endpoints URL [PATTERN]   Extract links, scripts and forms from a page
wayback-urls DOMAIN [PATTERN] List archived URLs from the Wayback Machine
jwt-inspect TOKEN             Decode a JWT and inspect its claims and expiry
rdap-domain DOMAIN            Look up domain registration data via RDAP
file-sha256 FILE [DIGEST]     Print or verify a SHA-256 digest
local-listeners               Show local listening sockets and available process details
recon-report [--fast] TARGET  Run the recon chain and print a sectioned report

Run 'security-help FUNCTION' for argument details.

Examples
  dns-records example.org
  dns-records _sip._tcp.example.org SRV
  dns-mail example.org selector1
  dns-wildcard example.org
  dns-axfr example.org
  dns-takeover old.example.org
  subdomain-enum example.org
  cert-subdomains example.org
  cert-subdomains example.org fullchain.pem
  tls-info example.org 443
  http-security-headers example.org
  http-methods example.org
  cors-check example.org null
  security-txt example.org
  url-endpoints example.org 'api|\.js$'
  wayback-urls example.org '\.js$'
  jwt-inspect eyJhbGciOiJub25lIn0.eyJzdWIiOiIxMjMifQ.
  rdap-domain example.org
  recon-report example.org
  ip-info 192.0.2.15/24
HELP
}

# Query the configured resolver. Keep empty answers distinct from DNS errors.
function _security_dns_query() {
  emulate -L zsh
  local label=$1 reply code line
  shift
  reply=$(command dig -r +time=3 +tries=1 +noall +comments +answer "$@" 2>&1) || {
    print -u2 -r -- "$label lookup failed${reply:+: $reply}"
    return 1
  }
  if [[ $reply == *'ignoring invalid type'* ]]; then
    print -u2 -r -- "$label: unsupported record type"
    return 2
  fi
  if [[ $reply != *'status: '* ]]; then
    print -u2 -r -- "$label: unexpected dig response: $reply"
    return 1
  fi
  code=${reply#*status: }
  code=${code%%,*}
  if [[ $code != NOERROR ]]; then
    print -u2 -r -- "$label: ${code:-missing DNS response}"
    [[ $code == NXDOMAIN ]] && return 1
    return 3
  fi
  local found=0
  for line in "${(@f)reply}"; do
    [[ -z $line || $line == ';'* ]] && continue
    print -r -- "$line"
    found=1
  done
  if (( ! found )); then
    print -r -- "$label: no records"
  fi
}

function dns-records() {
  emulate -L zsh
  local name=${1%.} rr result=0
  local -a types
  if (( $# == 0 )); then
    _security_usage dns-records
    return 2
  fi
  if [[ ! $name =~ '^[a-zA-Z0-9_][a-zA-Z0-9_-]{0,62}(\.[a-zA-Z0-9_-]{1,63})*$' ]] || (( ${#name} > 253 )); then
    _security_usage_error dns-records 'NAME must be a domain name in ASCII or punycode'
    return 2
  fi
  shift
  types=("${(@U)@}")
  (( $#types )) || types=(A AAAA CNAME MX NS SOA TXT CAA HTTPS SVCB SRV NAPTR SSHFP TLSA DS DNSKEY)
  for rr in "${types[@]}"; do
    if [[ ! $rr =~ '^[A-Z][A-Z0-9-]*$' || $rr == (AXFR|IXFR|TYPE25[12]) ]]; then
      _security_usage_error dns-records "invalid record type: $rr"
      return 2
    fi
  done
  for rr in "${types[@]}"; do
    _security_dns_query "$name $rr" -q "$name." -t "$rr" || {
      # A resolver can reject one type while answering the rest.
      (( $? == 3 )) || return 1
      result=1
    }
  done
  return $result
}

function dns-reverse() {
  emulate -L zsh
  if (( $# != 1 )); then
    _security_usage dns-reverse
    return 2
  fi
  if ! python3 -c 'import ipaddress,sys; ipaddress.ip_address(sys.argv[1])' "$1" 2>/dev/null; then
    _security_usage_error dns-reverse 'IP must be an IPv4 or IPv6 address'
    return 2
  fi
  _security_dns_query "$1 PTR" -x "$1"
}

function dns-mail() {
  emulate -L zsh
  if (( $# < 1 || $# > 2 )); then
    _security_usage dns-mail
    return 2
  fi
  dns-records "$1" MX TXT || return $?
  local result=0
  dns-records "_dmarc.$1" TXT || result=$?
  if [[ -n $2 ]]; then
    dns-records "$2._domainkey.$1" TXT || result=$?
  fi
  return $result
}

function ip-info() {
  emulate -L zsh
  if (( $# != 1 )); then
    _security_usage ip-info
    return 2
  fi
  if ! python3 -c 'import ipaddress,sys; ipaddress.ip_interface(sys.argv[1])' "$1" 2>/dev/null; then
    _security_usage_error ip-info 'IP_OR_CIDR must be an IPv4/IPv6 address or CIDR network'
    return 2
  fi
  python3 - "$1" <<'PY'
import ipaddress
import sys

try:
    interface = ipaddress.ip_interface(sys.argv[1])
except ValueError as error:
    sys.exit(str(error))
ip, network = interface.ip, interface.network
print(f"Address     {ip} (IPv{ip.version})")
print(f"Network     {network} ({network.num_addresses} addresses)")
print(f"Range       {network[0]} - {network[-1]}")
print(f"Reverse DNS {ip.reverse_pointer}")
flags = ("global", "private", "loopback", "link_local", "multicast", "reserved", "unspecified")
print("Flags      ", ", ".join(flag for flag in flags if getattr(ip, "is_" + flag)) or "none")
PY
}

function cert-info() {
  emulate -L zsh
  if (( $# != 1 )); then
    _security_usage cert-info
    return 2
  fi
  openssl x509 -in "$1" -noout -subject -issuer -dates -serial -sha256 -fingerprint -ext subjectAltName
}

function cert-subdomains() {
  emulate -L zsh
  setopt pipefail
  local domain=${1-}
  if (( $# == 0 )); then
    _security_usage cert-subdomains
    return 2
  fi
  if [[ ! $domain =~ '^[a-zA-Z0-9_][a-zA-Z0-9_-]{0,62}(\.[a-zA-Z0-9_-]{1,63})*$' ]] || (( ${#domain} > 253 )); then
    _security_usage_error cert-subdomains 'DOMAIN must be a domain name in ASCII or punycode'
    return 2
  fi
  shift

  if (( $# > 0 )); then
    local file
    for file in "$@"; do
      if [[ ! -r $file ]]; then
        print -u2 -r -- "cert-subdomains: cannot read $file"
        return 1
      fi
    done
    python3 - "$domain" "$@" <<'PY'
import re
import sys
from pathlib import Path

try:
    from cryptography.x509 import DNSName, ExtensionNotFound, SubjectAlternativeName, load_pem_x509_certificates
except ImportError:
    sys.exit("cert-subdomains requires Python cryptography 39 or newer")

domain = sys.argv[1].lower().removesuffix(".")
hostname = re.compile(r"[a-z0-9_-]{1,63}(?:\.[a-z0-9_-]{1,63})*")
if not hostname.fullmatch(domain):
    sys.exit("Expected a domain name in ASCII or punycode")

names, wildcards = set(), set()
failed = False
for filename in sys.argv[2:]:
    try:
        for cert in load_pem_x509_certificates(Path(filename).read_bytes()):
            try:
                san = cert.extensions.get_extension_for_class(SubjectAlternativeName).value
            except ExtensionNotFound:
                continue
            for entry in san.get_values_for_type(DNSName):
                name = entry.lower().removesuffix(".")
                if not name.endswith("." + domain) or not hostname.fullmatch(name.removeprefix("*.")):
                    continue
                if name.startswith("*."):
                    wildcards.add(name)
                else:
                    names.add(name)
    except (OSError, ValueError) as error:
        print(f"{filename}: {error}", file=sys.stderr)
        failed = True

for name in sorted(names) + sorted(wildcards):
    print(name)
if not names and not wildcards and not failed:
    print(f"No matching DNS names in certificates for {domain}", file=sys.stderr)
sys.exit(int(failed))
PY
    return $?
  fi

  local timeout=${CERT_SUBDOMAINS_TIMEOUT:-90}
  if [[ ! $timeout =~ '^[1-9][0-9]*$' ]]; then
    _security_usage_error cert-subdomains 'CERT_SUBDOMAINS_TIMEOUT must be a positive integer'
    return 2
  fi
  local tmp
  tmp=$(mktemp "${TMPDIR:-/tmp}/cert-subdomains.XXXXXXXX") || return 1
  {
    if ! command curl -fsS --compressed --max-time "$timeout" --retry 2 --retry-delay 2 \
        --retry-all-errors "https://crt.sh/?q=%25.$domain&output=json" -o "$tmp"; then
      print -u2 -r -- "cert-subdomains: certificate transparency lookup failed"
      return 1
    fi
    python3 - "$domain" "$tmp" <<'PY'
import json
import re
import sys

domain = sys.argv[1].lower().removesuffix(".")
hostname = re.compile(r"[a-z0-9_-]{1,63}(?:\.[a-z0-9_-]{1,63})*")
if not hostname.fullmatch(domain):
    sys.exit("Expected a domain name in ASCII or punycode")

try:
    with open(sys.argv[2], encoding="utf-8") as handle:
        entries = json.load(handle)
except (OSError, ValueError) as error:
    sys.exit(f"cert-subdomains: could not parse certificate transparency response: {error}")
if not isinstance(entries, list):
    sys.exit("cert-subdomains: unexpected certificate transparency response")

names, wildcards = set(), set()
for entry in entries:
    if not isinstance(entry, dict):
        continue
    value = entry.get("name_value", "")
    if not isinstance(value, str):
        continue
    for candidate in value.splitlines():
        name = candidate.strip().lower().removesuffix(".")
        if not name.endswith("." + domain) or not hostname.fullmatch(name.removeprefix("*.")):
            continue
        if name.startswith("*."):
            wildcards.add(name)
        else:
            names.add(name)

for name in sorted(names) + sorted(wildcards):
    print(name)
if not names and not wildcards:
    print(f"No matching DNS names in certificate transparency logs for {domain}", file=sys.stderr)
PY
  } always {
    command rm -f -- "$tmp"
  }
}

function file-sha256() {
  emulate -L zsh
  local digest
  if (( $# < 1 || $# > 2 )); then
    _security_usage file-sha256
    return 2
  fi
  if (( $# == 2 )) && [[ ! $2 =~ '^[a-fA-F0-9]{64}$' ]]; then
    _security_usage_error file-sha256 'EXPECTED_SHA256 must be 64 hexadecimal characters'
    return 2
  fi
  digest=$(openssl dgst -sha256 -r < "$1") || return 1
  digest=${digest%% *}
  if (( $# == 1 )); then
    print -r -- "$digest"
  elif [[ $digest == ${2:l} ]]; then
    print -r -- "$1: OK"
  else
    print -u2 -r -- "$1: SHA-256 mismatch (got $digest)"
    return 1
  fi
}

function local-listeners() {
  emulate -L zsh
  if (( $# != 0 )); then
    _security_usage local-listeners
    return 2
  fi
  if (( $+commands[ss] )); then
    ss -lntup
  else
    lsof -nP -iTCP -sTCP:LISTEN
  fi
}

function tls-info() {
  emulate -L zsh
  setopt pipefail
  local host=${1-} port=${2:-443}
  if (( $# < 1 || $# > 2 )); then
    _security_usage tls-info
    return 2
  fi
  if [[ -z $host ]]; then
    _security_usage_error tls-info 'HOST must be a hostname, IPv4 address, or IPv6 address'
    return 2
  fi
  if [[ ! $port =~ '^[0-9]{1,5}$' ]] || (( port < 1 || port > 65535 )); then
    _security_usage_error tls-info 'PORT must be an integer from 1 to 65535'
    return 2
  fi
  local -a cmd=(openssl s_client -connect "$host:$port" -showcerts)
  if [[ $host == *[a-zA-Z]* ]]; then
    cmd+=(-servername "$host")
  fi
  local output
  if (( $+commands[timeout] )); then
    output=$(command timeout 15 "${cmd[@]}" </dev/null 2>&1)
  else
    output=$(command "${cmd[@]}" </dev/null 2>&1)
  fi
  if [[ $output != *'-----BEGIN CERTIFICATE-----'* ]]; then
    print -u2 -r -- "tls-info: could not retrieve a certificate from $host:$port"
    [[ -n $output ]] && print -r -- "$output" | command tail -n 3 >&2
    return 1
  fi
  local cert=${output#*'-----BEGIN CERTIFICATE-----'}
  cert="-----BEGIN CERTIFICATE-----${cert%%-----END CERTIFICATE-----*}-----END CERTIFICATE-----"$'\n'
  local -a session
  session=("${(@f)$(print -r -- "$output" | command grep -E '^[[:space:]]*(Protocol|Cipher)[[:space:]]*:|Cipher is |Verify return code:|ALPN protocol:|No ALPN negotiated' | command sed 's/^[[:space:]]*//')}")
  if (( $#session )); then
    print -rl -- "${(@u)session}"
  fi
  print -r -- "$cert" | command openssl x509 -noout -subject -issuer -dates -serial -sha256 -fingerprint -ext subjectAltName
}

function http-security-headers() {
  emulate -L zsh
  local raw_url=${1-} url
  if (( $# != 1 )); then
    _security_usage http-security-headers
    return 2
  fi
  if ! url=$(_security_normalize_url "$raw_url"); then
    _security_usage_error http-security-headers 'URL must be an http:// or https:// URL, or a bare host'
    return 2
  fi
  local response
  response=$(command curl -sS -L --max-time 20 --max-redirs 5 -D - -o /dev/null "$url") || {
    print -u2 -r -- "http-security-headers: request failed for $url"
    return 1
  }
  local line key value status_line=''
  local -A headers
  local -a cookies
  for line in "${(@f)response}"; do
    line=${line%$'\r'}
    if [[ -z $line ]]; then
      continue
    elif [[ $line == HTTP/* ]]; then
      headers=()
      cookies=()
      status_line=$line
      continue
    elif [[ $line != *:* ]]; then
      continue
    fi
    key=${(L)${line%%:*}}
    value=${line#*:}
    value=${value#"${value%%[![:space:]]*}"}
    if [[ $key == set-cookie ]]; then
      cookies+=("$value")
    else
      headers[$key]+="${headers[$key]:+, }$value"
    fi
  done
  if [[ -z $status_line ]]; then
    print -u2 -r -- "http-security-headers: no HTTP response from $url"
    return 1
  fi
  print -r -- "URL     $url"
  print -r -- "Status  $status_line"
  print -r -- ''
  print -r -- 'Security headers:'
  local -a checks=(
    strict-transport-security
    content-security-policy
    x-content-type-options
    x-frame-options
    referrer-policy
    permissions-policy
    cross-origin-opener-policy
    cross-origin-embedder-policy
    cross-origin-resource-policy
  )
  for key in "${checks[@]}"; do
    if (( $+headers[$key] )); then
      printf '  %-30s %s\n' "$key" "${headers[$key]}"
    else
      printf '  %-30s %s\n' "$key" 'missing'
    fi
  done
  local -a disclosure
  for key in server x-powered-by; do
    (( $+headers[$key] )) && disclosure+=("$key")
  done
  if (( $#disclosure )); then
    print -r -- ''
    print -r -- 'Information disclosure:'
    for key in "${disclosure[@]}"; do
      printf '  %-30s %s\n' "$key" "${headers[$key]}"
    done
  fi
  if (( $#cookies )); then
    print -r -- ''
    print -r -- 'Cookies:'
    local cookie cookie_lower
    local -a missing
    for cookie in "${cookies[@]}"; do
      cookie_lower="; ${(L)cookie}"
      missing=()
      [[ $cookie_lower == *'; secure'* ]] || missing+=(Secure)
      [[ $cookie_lower == *'; httponly'* ]] || missing+=(HttpOnly)
      [[ $cookie_lower == *'; samesite='* ]] || missing+=(SameSite)
      if (( $#missing )); then
        printf '  %-30s missing: %s\n' "${cookie%%=*}" "${(j:, :)missing}"
      else
        printf '  %-30s Secure, HttpOnly, SameSite present\n' "${cookie%%=*}"
      fi
    done
  fi
}

function wayback-urls() {
  emulate -L zsh
  local domain=${1-} pattern=${2-}
  if (( $# < 1 || $# > 2 )); then
    _security_usage wayback-urls
    return 2
  fi
  domain=${domain#http://}
  domain=${domain#https://}
  domain=${domain%%/*}
  domain=${domain%.}
  if [[ ! $domain =~ '^[a-zA-Z0-9_][a-zA-Z0-9_-]{0,62}(\.[a-zA-Z0-9_-]{1,63})*$' ]] || (( ${#domain} > 253 )); then
    _security_usage_error wayback-urls 'DOMAIN must be a domain name in ASCII or punycode'
    return 2
  fi
  local url="https://web.archive.org/cdx/search/cdx?url=${domain}/*&output=txt&fl=original&collapse=urlkey&filter=statuscode:200"
  local body
  body=$(command curl -fsS --compressed --max-time 60 --retry 2 --retry-delay 2 "$url") || {
    print -u2 -r -- "wayback-urls: Wayback Machine lookup failed for $domain"
    return 1
  }
  if [[ -n $pattern ]]; then
    local filtered rc
    filtered=$(print -r -- "$body" | command grep -Ei -- "$pattern")
    rc=$?
    if (( rc > 1 )); then
      _security_usage_error wayback-urls "PATTERN is not a valid extended regex: $pattern"
      return 2
    fi
    [[ -n $filtered ]] && print -r -- "$filtered"
  elif [[ -n $body ]]; then
    print -r -- "$body"
  fi
  return 0
}

function _security_timeout() {
  emulate -L zsh
  local seconds=$1
  shift
  if (( $+commands[timeout] )); then
    command timeout "$seconds" "$@"
  else
    "$@"
  fi
}

function _security_final_headers() {
  emulate -L zsh
  local response=$1 line
  local -a block
  for line in "${(@f)response}"; do
    line=${line%$'\r'}
    if [[ $line == HTTP/* ]]; then
      block=()
    elif [[ -n $line ]]; then
      block+=("$line")
    fi
  done
  (( $#block )) && print -rl -- "${block[@]}"
  return 0
}

function dns-wildcard() {
  emulate -L zsh
  local domain=${1-}
  if (( $# != 1 )); then
    _security_usage dns-wildcard
    return 2
  fi
  domain=${domain%.}
  if [[ ! $domain =~ '^[a-zA-Z0-9_][a-zA-Z0-9_-]{0,62}(\.[a-zA-Z0-9_-]{1,63})*$' ]] || (( ${#domain} > 253 )); then
    _security_usage_error dns-wildcard 'DOMAIN must be a domain name in ASCII or punycode'
    return 2
  fi
  local label
  label="wildcard-$(od -An -N6 -tx1 /dev/urandom | tr -d ' \n')"
  local probe="${label}.${domain}"
  local rr reply code line found=0 result=0
  local -a records
  for rr in A AAAA CNAME; do
    reply=$(command dig -r +time=3 +tries=1 +noall +comments +answer -q "$probe." -t "$rr" 2>&1) || {
      print -u2 -r -- "dns-wildcard: $rr lookup failed${reply:+: $reply}"
      result=1
      continue
    }
    if [[ $reply != *'status: '* ]]; then
      print -u2 -r -- "dns-wildcard: unexpected dig response for $probe ($rr)"
      result=1
      continue
    fi
    code=${reply#*status: }
    code=${code%%,*}
    [[ $code == NOERROR ]] || continue
    for line in "${(@f)reply}"; do
      [[ -z $line || $line == ';'* ]] && continue
      records+=("$line")
      found=1
    done
  done
  if (( found )); then
    print -r -- "Wildcard DNS detected for $domain (random probe: $probe)"
    print -rl -- "${records[@]}"
  elif (( result )); then
    return 1
  else
    print -r -- "No wildcard DNS detected for $domain (random probe: $probe)"
  fi
  return $result
}

function dns-axfr() {
  emulate -L zsh
  local domain=${1-}
  if (( $# < 1 )); then
    _security_usage dns-axfr
    return 2
  fi
  domain=${domain%.}
  if [[ ! $domain =~ '^[a-zA-Z0-9_][a-zA-Z0-9_-]{0,62}(\.[a-zA-Z0-9_-]{1,63})*$' ]] || (( ${#domain} > 253 )); then
    _security_usage_error dns-axfr 'DOMAIN must be a domain name in ASCII or punycode'
    return 2
  fi
  shift
  local -a candidates
  if (( $# > 0 )); then
    candidates=("$@")
  else
    local reply
    reply=$(command dig -r +time=3 +tries=1 +short NS "$domain." 2>&1) || {
      print -u2 -r -- "dns-axfr: could not resolve nameservers for $domain"
      return 1
    }
    candidates=("${(@f)reply}")
  fi
  local ns
  local -a valid
  for ns in "${candidates[@]}"; do
    ns=${ns%.}
    [[ -z $ns ]] && continue
    if [[ ! $ns =~ '^[a-zA-Z0-9][a-zA-Z0-9.:-]*$' ]]; then
      _security_usage_error dns-axfr "invalid nameserver: $ns"
      return 2
    fi
    valid+=("$ns")
  done
  if (( $#valid == 0 )); then
    print -u2 -r -- "dns-axfr: no nameservers found for $domain"
    return 1
  fi
  local result=0 output line reason
  for ns in "${valid[@]}"; do
    output=$(command dig -r +time=5 +tries=1 "@$ns" "$domain." AXFR 2>&1) || {
      print -u2 -r -- "$ns: transfer failed"
      result=1
      continue
    }
    if [[ $output == *'XFR size:'* && $output != *'Transfer failed'* && $output != *'status: REFUSED'* && $output != *'status: NOTAUTH'* && $output != *'status: FAILED'* ]]; then
      print -r -- "$ns: zone transfer succeeded"
      for line in "${(@f)output}"; do
        [[ -z $line || $line == ';'* ]] && continue
        print -r -- "$line"
      done
    else
      reason='refused or failed'
      if [[ $output == *'connection timed out'* || $output == *'no servers could be reached'* ]]; then
        reason='connection failed'
      elif [[ $output == *'status: REFUSED'* ]]; then
        reason='refused'
      elif [[ $output == *'status: NOTAUTH'* ]]; then
        reason='not authoritative'
      fi
      print -r -- "$ns: AXFR $reason"
    fi
  done
  return $result
}

function dns-takeover() {
  emulate -L zsh
  if (( $# == 0 )); then
    _security_usage dns-takeover
    return 2
  fi
  local target current cname provider chain_text status_line comments answer kind
  local result=0
  local -a chain
  local -i depth
  for target in "$@"; do
    target=${(L)${target%.}}
    if [[ ! $target =~ '^[a-zA-Z0-9_][a-zA-Z0-9_-]{0,62}(\.[a-zA-Z0-9_-]{1,63})*$' ]]; then
      _security_usage_error dns-takeover "invalid hostname: $target"
      return 2
    fi
    current=$target
    chain=("$target")
    depth=0
    while (( depth < 10 )); do
      cname=$(command dig -r +time=3 +tries=1 +short CNAME "$current." 2>/dev/null | command head -n 1)
      cname=${(L)${cname%.}}
      [[ -z $cname || $cname == "$current" ]] && break
      (( ${chain[(Ie)$cname]} )) && break
      chain+=("$cname")
      current=$cname
      (( depth++ ))
    done
    if (( ${#chain} == 1 )); then
      print -r -- "$target: no CNAME record"
      continue
    fi
    comments=$(command dig -r +time=3 +tries=1 +noall +comments "$current." A 2>&1)
    status_line=''
    if [[ $comments == *'status: '* ]]; then
      status_line=${comments#*status: }
      status_line=${status_line%%,*}
    fi
    if [[ $status_line != NXDOMAIN && $status_line != NOERROR ]]; then
      print -u2 -r -- "dns-takeover: DNS lookup failed for $current (${status_line:-no status})"
      result=1
      continue
    fi
    answer=$(
      command dig -r +time=3 +tries=1 +short A "$current." 2>/dev/null
      command dig -r +time=3 +tries=1 +short AAAA "$current." 2>/dev/null
    )
    provider=''
    case $current in
      *.amazonaws.com) provider='AWS' ;;
      *.cloudfront.net) provider='AWS CloudFront' ;;
      *.herokuapp.com|*.herokudns.com) provider='Heroku' ;;
      *.github.io) provider='GitHub Pages' ;;
      *.azurewebsites.net) provider='Azure Web Apps' ;;
      *.cloudapp.azure.com|*.cloudapp.net) provider='Azure Cloud Services' ;;
      *.trafficmanager.net) provider='Azure Traffic Manager' ;;
      *.fastly.net) provider='Fastly' ;;
      *.pantheonsite.io) provider='Pantheon' ;;
      *.zendesk.com) provider='Zendesk' ;;
      *.readthedocs.io) provider='Read the Docs' ;;
      *.surge.sh) provider='Surge' ;;
      *.bitbucket.io) provider='Bitbucket' ;;
      *.netlify.app|*.netlify.com) provider='Netlify' ;;
      *.vercel.app|*.vercel-dns.com) provider='Vercel' ;;
      *.wordpress.com) provider='WordPress.com' ;;
      *.statuspage.io) provider='Statuspage' ;;
      *.fly.dev) provider='Fly.io' ;;
      *.ghost.io) provider='Ghost' ;;
      *.tumblr.com) provider='Tumblr' ;;
      *.shopify.com) provider='Shopify' ;;
    esac
    chain_text=${(j: -> :)chain}
    if [[ $status_line == NXDOMAIN || -z $answer ]]; then
      if [[ $status_line == NXDOMAIN ]]; then
        kind='dangling CNAME, target NXDOMAIN'
      else
        kind='dangling CNAME, target has no A/AAAA'
      fi
      print -r -- "$chain_text [$kind${provider:+ - $provider}]"
      if [[ $status_line == NXDOMAIN ]]; then
        print -r -- "  $current does not exist (NXDOMAIN)"
      else
        print -r -- "  $current returned $status_line with no A/AAAA records"
      fi
    else
      print -r -- "$chain_text [resolves${provider:+ - $provider}]"
    fi
  done
  return $result
}

function subdomain-enum() {
  emulate -L zsh
  local domain=${1-}
  if (( $# != 1 )); then
    _security_usage subdomain-enum
    return 2
  fi
  domain=${domain%.}
  if [[ ! $domain =~ '^[a-zA-Z0-9_][a-zA-Z0-9_-]{0,62}(\.[a-zA-Z0-9_-]{1,63})*$' ]] || (( ${#domain} > 253 )); then
    _security_usage_error subdomain-enum 'DOMAIN must be a domain name in ASCII or punycode'
    return 2
  fi
  local timeout=${SUBDOMAIN_ENUM_TIMEOUT:-120}
  if [[ ! $timeout =~ '^[1-9][0-9]*$' ]]; then
    _security_usage_error subdomain-enum 'SUBDOMAIN_ENUM_TIMEOUT must be a positive integer'
    return 2
  fi
  local tmp
  tmp=$(mktemp "${TMPDIR:-/tmp}/subdomain-enum.XXXXXXXX") || return 1
  {
    : > "$tmp" || return 1
    if (( $+commands[subfinder] )); then
      _security_timeout "$timeout" subfinder -d "$domain" -silent 2>/dev/null >> "$tmp"
    fi
    cert-subdomains "$domain" 2>/dev/null >> "$tmp" || true
    if [[ ${SUBDOMAIN_ENUM_AMASS:-0} == 1 ]] && (( $+commands[amass] )); then
      local amass_timeout=${SUBDOMAIN_ENUM_AMASS_TIMEOUT:-180}
      if [[ ! $amass_timeout =~ '^[1-9][0-9]*$' ]]; then
        _security_usage_error subdomain-enum 'SUBDOMAIN_ENUM_AMASS_TIMEOUT must be a positive integer'
        return 2
      fi
      _security_timeout "$amass_timeout" amass enum -passive -silent -d "$domain" 2>/dev/null >> "$tmp"
    fi
    python3 - "$domain" "$tmp" <<'PY'
import re
import sys

domain = sys.argv[1].lower().removesuffix(".")
hostname = re.compile(r"[a-z0-9_-]{1,63}(?:\.[a-z0-9_-]{1,63})*")
if not hostname.fullmatch(domain):
    sys.exit("subdomain-enum: expected a domain name in ASCII or punycode")

names, wildcards = set(), set()
try:
    with open(sys.argv[2], encoding="utf-8", errors="replace") as handle:
        for raw in handle:
            name = raw.strip().lower().removesuffix(".")
            if not name:
                continue
            if not name.endswith("." + domain):
                continue
            base = name.removeprefix("*.")
            if not hostname.fullmatch(base):
                continue
            if name.startswith("*."):
                wildcards.add(name)
            else:
                names.add(name)
except OSError as error:
    sys.exit(f"subdomain-enum: could not read results: {error}")

for name in sorted(names) + sorted(wildcards):
    print(name)
if not names and not wildcards:
    print(f"No subdomains found for {domain}", file=sys.stderr)
PY
  } always {
    command rm -f -- "$tmp"
  }
}

function security-txt() {
  emulate -L zsh
  local domain=${1-}
  if (( $# != 1 )); then
    _security_usage security-txt
    return 2
  fi
  domain=${domain%.}
  if [[ ! $domain =~ '^[a-zA-Z0-9_][a-zA-Z0-9_-]{0,62}(\.[a-zA-Z0-9_-]{1,63})*$' ]] || (( ${#domain} > 253 )); then
    _security_usage_error security-txt 'DOMAIN must be a domain name in ASCII or punycode'
    return 2
  fi
  local url="https://${domain}/.well-known/security.txt"
  local body
  body=$(command curl -fsSL --max-time 15 --max-redirs 5 "$url" 2>/dev/null) || {
    print -u2 -r -- "security-txt: no security.txt found for $domain"
    return 1
  }
  local line key value
  local -A fields
  for line in "${(@f)body}"; do
    line=${line%$'\r'}
    [[ -z $line || $line == '#'* || $line != *:* ]] && continue
    key=${(L)${line%%:*}}
    value=${line#*:}
    value=${value#"${value%%[![:space:]]*}"}
    value=${value%"${value##*[![:space:]]}"}
    [[ -n $value ]] || continue
    fields[$key]+="${fields[$key]:+, }$value"
  done
  if (( ${#fields} == 0 )); then
    print -u2 -r -- "security-txt: no fields found at $url"
    return 1
  fi
  if (( $+fields[expires] )); then
    if python3 -c 'import datetime as d, sys
try:
    x = d.datetime.fromisoformat(sys.argv[1].replace("Z", "+00:00"))
except ValueError:
    sys.exit(2)
if x.tzinfo is None:
    x = x.replace(tzinfo=d.timezone.utc)
sys.exit(0 if x <= d.datetime.now(d.timezone.utc) else 1)' "${fields[expires]}" 2>/dev/null; then
      fields[expires]+=' (expired)'
    fi
  fi
  print -r -- "URL      $url"
  local -a keys=(contact expires encryption acknowledgment preferred-languages canonical policy hiring)
  local -A labels=(contact Contact expires Expires encryption Encryption acknowledgment Acknowledgment preferred-languages Preferred-Languages canonical Canonical policy Policy hiring Hiring)
  local known
  for known in "${keys[@]}"; do
    (( $+fields[$known] )) && printf '%-20s %s\n' "${labels[$known]}" "${fields[$known]}"
  done
  local -a rest
  for key in "${(@k)fields}"; do
    (( $+labels[$key] )) || rest+=("$key")
  done
  for key in "${(o)rest[@]}"; do
    printf '%-20s %s\n' "$key" "${fields[$key]}"
  done
  return 0
}

function cors-check() {
  emulate -L zsh
  local raw_url=${1-} raw_origin=${2:-https://evil.example} url origin
  if (( $# < 1 || $# > 2 )); then
    _security_usage cors-check
    return 2
  fi
  if ! url=$(_security_normalize_url "$raw_url"); then
    _security_usage_error cors-check 'URL must be an http:// or https:// URL, or a bare host'
    return 2
  fi
  if ! origin=$(_security_normalize_origin "$raw_origin"); then
    _security_usage_error cors-check 'ORIGIN must be null, an http:// or https:// origin, or a bare HOST[:PORT]'
    return 2
  fi
  local response
  response=$(command curl -sS -L --max-time 20 --max-redirs 5 -H "Origin: $origin" -D - -o /dev/null "$url") || {
    print -u2 -r -- "cors-check: request failed for $url"
    return 1
  }
  local line key value
  local -A h
  for line in "${(@f)$(_security_final_headers "$response")}"; do
    [[ $line == *:* ]] || continue
    key=${(L)${line%%:*}}
    value=${line#*:}
    value=${value#"${value%%[![:space:]]*}"}
    h[$key]=$value
  done
  local acao=${h[access-control-allow-origin]-}
  local acac=${(L)${h[access-control-allow-credentials]-}}
  print -r -- "URL      $url"
  print -r -- "Origin   $origin"
  print -r -- ''
  print -r -- 'CORS headers:'
  local header shown=0
  for header in access-control-allow-origin access-control-allow-credentials access-control-allow-methods access-control-allow-headers access-control-expose-headers vary; do
    if [[ -n ${h[$header]-} ]]; then
      printf '  %-34s %s\n' "$header" "${h[$header]}"
      shown=1
    fi
  done
  (( shown )) || print -r -- '  (none)'
  print -r -- ''
  print -r -- 'Findings:'
  local -a findings
  if [[ -z $acao ]]; then
    findings+=('No Access-Control-Allow-Origin header returned for this origin')
  elif [[ $acao == '*' ]]; then
    findings+=('Wildcard Access-Control-Allow-Origin allows any origin')
    [[ $acac == true ]] && findings+=('Wildcard ACAO combined with Allow-Credentials: true (misconfigured)')
  elif [[ ${(L)acao} == ${(L)origin} ]]; then
    findings+=('Arbitrary origin is reflected in Access-Control-Allow-Origin')
    [[ $acac == true ]] && findings+=('Reflected origin with Allow-Credentials: true allows credentialed cross-origin reads (high risk)')
  elif [[ ${(L)acao} == 'null' ]]; then
    findings+=('Access-Control-Allow-Origin is null (sandboxed origins can read responses)')
  else
    findings+=("Access-Control-Allow-Origin allows: $acao")
  fi
  local finding
  for finding in "${findings[@]}"; do
    print -r -- "  - $finding"
  done
  return 0
}

function http-methods() {
  emulate -L zsh
  local raw_url=${1-} url
  if (( $# != 1 )); then
    _security_usage http-methods
    return 2
  fi
  if ! url=$(_security_normalize_url "$raw_url"); then
    _security_usage_error http-methods 'URL must be an http:// or https:// URL, or a bare host'
    return 2
  fi
  local response
  response=$(command curl -sS -L --max-time 20 --max-redirs 5 -X OPTIONS -D - -o /dev/null "$url") || {
    print -u2 -r -- "http-methods: request failed for $url"
    return 1
  }
  local line key value status_line=''
  local -A headers
  for line in "${(@f)response}"; do
    line=${line%$'\r'}
    if [[ -z $line ]]; then
      continue
    elif [[ $line == HTTP/* ]]; then
      headers=()
      status_line=$line
      continue
    elif [[ $line != *:* ]]; then
      continue
    fi
    key=${(L)${line%%:*}}
    value=${line#*:}
    value=${value#"${value%%[![:space:]]*}"}
    if [[ -n ${headers[$key]-} ]]; then
      headers[$key]+=", $value"
    else
      headers[$key]=$value
    fi
  done
  if [[ -z $status_line ]]; then
    print -u2 -r -- "http-methods: no HTTP response from $url"
    return 1
  fi
  print -r -- "URL     $url"
  print -r -- "Status  $status_line"
  local found=0
  for key in allow access-control-allow-methods; do
    if [[ -n ${headers[$key]-} ]]; then
      if [[ $key == allow ]]; then
        printf '%-32s %s\n' 'Allow' "${headers[$key]}"
      else
        printf '%-32s %s\n' 'Access-Control-Allow-Methods' "${headers[$key]}"
      fi
      found=1
    fi
  done
  (( found )) || print -r -- 'No Allow or Access-Control-Allow-Methods header advertised.'
  return 0
}

function url-endpoints() {
  emulate -L zsh
  local raw_url=${1-} pattern=${2-} url
  if (( $# < 1 || $# > 2 )); then
    _security_usage url-endpoints
    return 2
  fi
  if ! url=$(_security_normalize_url "$raw_url"); then
    _security_usage_error url-endpoints 'URL must be an http:// or https:// URL, or a bare host'
    return 2
  fi
  local tmp final_url output rc
  tmp=$(mktemp "${TMPDIR:-/tmp}/url-endpoints.XXXXXXXX") || return 1
  {
    final_url=$(command curl -fsSL --max-time 20 --max-redirs 5 -o "$tmp" -w '%{url_effective}' "$url") || {
      print -u2 -r -- "url-endpoints: request failed for $url"
      return 1
    }
    output=$(python3 - "$final_url" "$tmp" <<'PY'
import sys
from html.parser import HTMLParser
from urllib.parse import urldefrag, urljoin, urlparse

class Parser(HTMLParser):
    def __init__(self, base):
        super().__init__(convert_charrefs=True)
        self.base = base
        self.urls = set()

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if tag == "base" and attrs.get("href"):
            self.base = urljoin(self.base, attrs["href"].strip())
            return
        candidates = []
        if tag in ("a", "link", "area"):
            candidates.append(attrs.get("href"))
        if tag in ("script", "img", "iframe", "embed", "source", "video", "audio", "track"):
            candidates.append(attrs.get("src"))
        if tag == "form":
            candidates.append(attrs.get("action"))
        if tag == "object":
            candidates.append(attrs.get("data"))
        for value in candidates:
            if not value:
                continue
            value = value.strip()
            if not value or value.startswith(("javascript:", "mailto:", "tel:", "data:", "#")):
                continue
            resolved = urljoin(self.base, value)
            parsed = urlparse(resolved)
            if parsed.scheme not in ("http", "https"):
                continue
            self.urls.add(urldefrag(resolved)[0])

parser = Parser(sys.argv[1])
try:
    with open(sys.argv[2], encoding="utf-8", errors="replace") as handle:
        parser.feed(handle.read())
except OSError as error:
    sys.exit(f"url-endpoints: could not read response: {error}")
for endpoint in sorted(parser.urls):
    print(endpoint)
PY
)
    rc=$?
    (( rc == 0 )) || return $rc
    if [[ -n $pattern ]]; then
      local filtered grep_rc
      filtered=$(print -r -- "$output" | command grep -Ei -- "$pattern")
      grep_rc=$?
      if (( grep_rc > 1 )); then
        _security_usage_error url-endpoints "PATTERN is not a valid extended regex: $pattern"
        return 2
      fi
      [[ -n $filtered ]] && print -r -- "$filtered"
    elif [[ -n $output ]]; then
      print -r -- "$output"
    fi
  } always {
    command rm -f -- "$tmp"
  }
  return 0
}

function jwt-inspect() {
  emulate -L zsh
  if (( $# != 1 )); then
    _security_usage jwt-inspect
    return 2
  fi
  python3 - "$1" <<'PY'
import base64
import json
import sys
import time
from datetime import datetime, timezone

raw = sys.argv[1].strip()
if raw.lower().startswith("bearer "):
    raw = raw[7:].strip()
parts = raw.split(".")
if len(parts) != 3:
    sys.exit(f"jwt-inspect: expected a compact JWT with 3 parts, got {len(parts)}")
if not parts[0] or not parts[1]:
    sys.exit("jwt-inspect: missing header or payload")

def decode(part, name):
    try:
        padded = part + "=" * (-len(part) % 4)
        return json.loads(base64.urlsafe_b64decode(padded.encode("ascii")))
    except Exception as error:
        sys.exit(f"jwt-inspect: could not decode {name}: {error}")

header = decode(parts[0], "header")
payload = decode(parts[1], "payload")
if not isinstance(header, dict) or not isinstance(payload, dict):
    sys.exit("jwt-inspect: header and payload must be JSON objects")

print("Header")
print(json.dumps(header, indent=2, sort_keys=True))
print()
print("Payload")
print(json.dumps(payload, indent=2, sort_keys=True))

warnings = []
alg = header.get("alg")
if not isinstance(alg, str) or not alg:
    warnings.append('missing "alg" header')
elif alg.lower() == "none":
    warnings.append('unsigned token (alg is "none")')

print()
print("Claims")
for claim, label in (("iss", "Issuer"), ("sub", "Subject"), ("aud", "Audience"), ("jti", "JWT ID")):
    if claim in payload:
        value = payload[claim]
        if isinstance(value, list):
            value = ", ".join(map(str, value))
        print(f"  {label:<12} {value}")
now = time.time()
for claim, label in (("iat", "Issued at"), ("nbf", "Not before"), ("exp", "Expires")):
    if claim not in payload:
        continue
    value = payload[claim]
    if not isinstance(value, (int, float)):
        print(f"  {label:<12} {value}")
        continue
    try:
        stamp = datetime.fromtimestamp(value, timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    except (OverflowError, OSError, ValueError):
        print(f"  {label:<12} {value}")
        continue
    note = ""
    if claim == "exp":
        if value <= now:
            note = " (EXPIRED)"
            warnings.append("token is expired")
        else:
            remaining = int(value - now)
            note = f" (in {remaining // 86400}d {(remaining % 86400) // 3600}h)"
    elif claim == "nbf" and value > now:
        note = " (not yet valid)"
        warnings.append("token is not yet valid")
    print(f"  {label:<12} {stamp}{note}")
if "scope" in payload or "scp" in payload:
    scope = payload.get("scope", payload.get("scp"))
    if isinstance(scope, list):
        scope = " ".join(map(str, scope))
    print(f"  {'Scope':<12} {scope}")

if warnings:
    print()
    print("Warnings")
    for warning in warnings:
        print(f"  ! {warning}")
PY
}

function rdap-domain() {
  emulate -L zsh
  local domain=${1-}
  if (( $# != 1 )); then
    _security_usage rdap-domain
    return 2
  fi
  domain=${domain%.}
  if [[ ! $domain =~ '^[a-zA-Z0-9_][a-zA-Z0-9_-]{0,62}(\.[a-zA-Z0-9_-]{1,63})*$' ]] || (( ${#domain} > 253 )); then
    _security_usage_error rdap-domain 'DOMAIN must be a domain name in ASCII or punycode'
    return 2
  fi
  local tmp
  tmp=$(mktemp "${TMPDIR:-/tmp}/rdap-domain.XXXXXXXX") || return 1
  {
    if ! command curl -fsSL --max-time 20 --max-redirs 5 -H 'Accept: application/rdap+json' \
        "https://rdap.org/domain/${domain}" -o "$tmp"; then
      print -u2 -r -- "rdap-domain: lookup failed for $domain"
      return 1
    fi
    python3 - "$domain" "$tmp" <<'PY'
import json
import sys

try:
    with open(sys.argv[2], encoding="utf-8") as handle:
        data = json.load(handle)
except (OSError, ValueError) as error:
    sys.exit(f"rdap-domain: could not parse RDAP response: {error}")
if not isinstance(data, dict):
    sys.exit("rdap-domain: unexpected RDAP response")

def entity_name(entity):
    vcard = entity.get("vcardArray")
    if isinstance(vcard, list) and len(vcard) > 1 and isinstance(vcard[1], list):
        for item in vcard[1]:
            if isinstance(item, list) and len(item) >= 4 and item[0] in ("fn", "org"):
                value = item[3]
                if isinstance(value, list):
                    value = " ".join(str(part) for part in value if part)
                if value:
                    return str(value)
    return str(entity.get("handle") or "")

def entity_email(entity):
    vcard = entity.get("vcardArray")
    if isinstance(vcard, list) and len(vcard) > 1 and isinstance(vcard[1], list):
        for item in vcard[1]:
            if isinstance(item, list) and len(item) >= 4 and item[0] == "email":
                return str(item[3])
    return ""

registrar = ""
abuse = ""
for entity in data.get("entities") or []:
    if not isinstance(entity, dict):
        continue
    roles = entity.get("roles") or []
    if "registrar" in roles and not registrar:
        registrar = entity_name(entity)
    if "abuse" in roles and not abuse:
        name = entity_name(entity)
        email = entity_email(entity)
        abuse = f"{email} ({name})" if email and name else (email or name)
    if not abuse:
        for child in entity.get("entities") or []:
            if not isinstance(child, dict):
                continue
            if "abuse" in (child.get("roles") or []):
                name = entity_name(child)
                email = entity_email(child)
                if email or name:
                    abuse = f"{email} ({name})" if email and name else (email or name)
                    break

print(f"Domain       {data.get('ldhName') or sys.argv[1]}")
if data.get("unicodeName"):
    print(f"Unicode      {data['unicodeName']}")
if data.get("handle"):
    print(f"Handle       {data['handle']}")
if registrar:
    print(f"Registrar    {registrar}")
if abuse:
    print(f"Abuse        {abuse}")
statuses = data.get("status") or []
if statuses:
    print(f"Status       {', '.join(map(str, statuses))}")

events = {}
for event in data.get("events") or []:
    if isinstance(event, dict):
        action = event.get("eventAction")
        date = event.get("eventDate")
        if action and date:
            events[str(action)] = str(date)
labels = (
    ("registration", "Registered"),
    ("expiration", "Expires"),
    ("last changed", "Changed"),
    ("transfer", "Transferred"),
    ("last update of RDAP database", "RDAP updated"),
)
for action, label in labels:
    if action in events:
        print(f"{label:<13}{events[action]}")
for action in sorted(set(events) - {name for name, _ in labels}):
    print(f"{action:<13}{events[action]}")

nameservers = []
for ns in data.get("nameservers") or []:
    if isinstance(ns, dict):
        name = ns.get("ldhName")
        if name:
            nameservers.append(str(name))
if nameservers:
    print("Nameservers")
    for name in nameservers:
        print(f"  {name}")

dnssec = data.get("secureDNS")
if isinstance(dnssec, dict):
    signed = bool(dnssec.get("delegationSigned"))
    print(f"DNSSEC       {'signed' if signed else 'unsigned'}")
PY
  } always {
    command rm -f -- "$tmp"
  }
}

function _recon_parse_target() {
  emulate -L zsh
  local raw=$1 url parsed
  [[ -z $raw || $raw == *[[:space:]]* ]] && return 1
  if [[ $raw == http://* || $raw == https://* ]]; then
    url=$raw
  elif [[ $raw == *://* ]]; then
    return 1
  else
    url="https://${raw}"
  fi
  parsed=$(python3 -c 'import sys, urllib.parse
u = urllib.parse.urlsplit(sys.argv[1])
if not u.hostname:
    sys.exit(1)
print(u.geturl())
print(u.hostname.lower())
print(u.port or "")' "$url" 2>/dev/null) || return 1
  local -a parts
  parts=("${(@f)parsed}")
  (( $#parts >= 2 )) || return 1
  print -rl -- "${parts[@]}"
}

function _recon_report_section() {
  emulate -L zsh
  local index=$1 total=$2 title=$3 max_lines=$4
  shift 4
  local output rc status_label status_color
  output=$("$@" 2>&1)
  rc=$?
  if (( rc == 0 )); then
    status_label=' OK '
    status_color=$c_green
    (( _recon_ok++ ))
  elif (( rc == 1 )); then
    status_label='WARN'
    status_color=$c_yellow
    (( _recon_warn++ ))
  else
    status_label='FAIL'
    status_color=$c_red
    (( _recon_fail++ ))
  fi
  local rule='━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━'
  printf '%s%s%s\n' "$c_dim" "$rule" "$c_reset"
  printf ' %s[%02d/%02d]%s %s%s%s %s[%s]%s\n' \
    "$c_dim" "$index" "$total" "$c_reset" \
    "$c_bold" "$title" "$c_reset" \
    "$status_color" "$status_label" "$c_reset"
  local -a lines
  if [[ -n $output ]]; then
    lines=("${(@f)output}")
  else
    lines=()
  fi
  local line
  local -i shown=0
  if (( ${#lines} == 0 )); then
    print -r -- "  ${c_dim}(no output)${c_reset}"
  else
    for line in "${lines[@]}"; do
      (( shown >= max_lines )) && break
      print -r -- "  $line"
      (( shown++ ))
    done
    if (( ${#lines} > max_lines )); then
      print -r -- "  ${c_dim}... $(( ${#lines} - max_lines )) more line(s) omitted (set RECON_MAX_LINES to show more)${c_reset}"
    fi
  fi
  return 0
}

function _recon_report_skip() {
  emulate -L zsh
  local index=$1 total=$2 title=$3 reason=$4
  (( _recon_skip++ ))
  local rule='━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━'
  printf '%s%s%s\n' "$c_dim" "$rule" "$c_reset"
  printf ' %s[%02d/%02d]%s %s%s%s %s[SKIP]%s\n' \
    "$c_dim" "$index" "$total" "$c_reset" \
    "$c_bold" "$title" "$c_reset" \
    "$c_yellow" "$c_reset"
  print -r -- "  ${c_dim}Skipped: $reason${c_reset}"
  return 0
}

function recon-report() {
  emulate -L zsh
  local fast=0
  while (( $# > 0 )); do
    case $1 in
      --fast|-f)
        fast=1
        shift
        ;;
      -h|--help)
        _security_usage recon-report
        return 0
        ;;
      --)
        shift
        break
        ;;
      -*)
        _security_usage_error recon-report "unknown option: $1"
        return 2
        ;;
      *)
        break
        ;;
    esac
  done
  if (( $# != 1 )); then
    _security_usage recon-report
    return 2
  fi
  local target=$1
  local max_lines=${RECON_MAX_LINES:-40}
  if [[ ! $max_lines =~ '^[1-9][0-9]*$' ]]; then
    _security_usage_error recon-report 'RECON_MAX_LINES must be a positive integer'
    return 2
  fi
  local parsed
  parsed=$(_recon_parse_target "$target") || {
    _security_usage_error recon-report 'TARGET must be a domain, bare host, or http(s) URL'
    return 2
  }
  local -a parts
  parts=("${(@f)parsed}")
  local url=${parts[1]} domain=${parts[2]} tls_port=${parts[3]:-443}
  local SUBDOMAIN_ENUM_TIMEOUT=${RECON_SUBFINDER_TIMEOUT:-60}
  local CERT_SUBDOMAINS_TIMEOUT=${RECON_CT_TIMEOUT:-45}
  local cors_origin=${RECON_CORS_ORIGIN:-https://evil.example}
  local c_reset c_bold c_cyan c_green c_yellow c_red c_dim
  if [[ -t 1 && -z ${NO_COLOR-} ]]; then
    c_reset=$'\e[0m'
    c_bold=$'\e[1m'
    c_cyan=$'\e[36m'
    c_green=$'\e[32m'
    c_yellow=$'\e[33m'
    c_red=$'\e[31m'
    c_dim=$'\e[2m'
  else
    c_reset='' c_bold='' c_cyan='' c_green='' c_yellow='' c_red='' c_dim=''
  fi
  local _recon_ok=0 _recon_warn=0 _recon_fail=0 _recon_skip=0
  local total=13
  local started=${EPOCHSECONDS:-$(date +%s)}
  local rule='━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━'
  printf '%s%s%s\n' "$c_dim" "$rule" "$c_reset"
  print -r -- " ${c_bold}${c_cyan}RECON REPORT${c_reset} ${c_dim}·${c_reset} ${c_bold}${domain}${c_reset}"
  print -r -- " ${c_dim}Target:${c_reset}  $url"
  print -r -- " ${c_dim}Started:${c_reset} $(date -u +%Y-%m-%dT%H:%M:%SZ)"

  _recon_report_section 1 "$total" 'DNS records' "$max_lines" \
    dns-records "$domain" A AAAA CNAME NS SOA CAA HTTPS SVCB
  _recon_report_section 2 "$total" 'Mail security (MX/TXT/SPF/DMARC)' "$max_lines" \
    dns-mail "$domain"
  _recon_report_section 3 "$total" 'Wildcard DNS' "$max_lines" \
    dns-wildcard "$domain"
  if (( fast )); then
    _recon_report_skip 4 "$total" 'DNS zone transfer' 'disabled by --fast'
  else
    _recon_report_section 4 "$total" 'DNS zone transfer' "$max_lines" \
      dns-axfr "$domain"
  fi
  _recon_report_section 5 "$total" 'Domain registration (RDAP)' "$max_lines" \
    rdap-domain "$domain"
  if (( fast )); then
    _recon_report_skip 6 "$total" 'Subdomain enumeration' 'disabled by --fast'
  else
    _recon_report_section 6 "$total" 'Subdomain enumeration' "$max_lines" \
      subdomain-enum "$domain"
  fi
  _recon_report_section 7 "$total" 'TLS certificate' "$max_lines" \
    tls-info "$domain" "$tls_port"
  _recon_report_section 8 "$total" 'HTTP security headers' "$max_lines" \
    http-security-headers "$url"
  _recon_report_section 9 "$total" 'HTTP methods' "$max_lines" \
    http-methods "$url"
  _recon_report_section 10 "$total" 'CORS check' "$max_lines" \
    cors-check "$url" "$cors_origin"
  _recon_report_section 11 "$total" 'security.txt' "$max_lines" \
    security-txt "$domain"
  _recon_report_section 12 "$total" 'URL endpoints' "$max_lines" \
    url-endpoints "$url"
  if (( fast )); then
    _recon_report_skip 13 "$total" 'Wayback URLs' 'disabled by --fast'
  else
    _recon_report_section 13 "$total" 'Wayback URLs' "$max_lines" \
      wayback-urls "$domain"
  fi

  local finished=${EPOCHSECONDS:-$(date +%s)}
  local elapsed=$(( finished - started ))
  printf '%s%s%s\n' "$c_dim" "$rule" "$c_reset"
  print -r -- " ${c_bold}Summary:${c_reset} ${c_green}${_recon_ok} ok${c_reset}, ${c_yellow}${_recon_warn} warn${c_reset}, ${c_red}${_recon_fail} fail${c_reset}, ${c_dim}${_recon_skip} skipped${c_reset} in ${elapsed}s"
  return 0
}
