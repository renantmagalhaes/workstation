"""Offline input parsing for the Zsh security helpers."""

import base64
import ipaddress
import json
import math
import time
import re
import sys
from datetime import datetime, timezone
from urllib.parse import urlsplit


def host_kind(host):
    try:
        return str(ipaddress.ip_address(host).version)
    except ValueError:
        pass
    name = host.removesuffix(".").encode("idna").decode("ascii")
    if len(name) > 253 or not all(
        re.fullmatch(r"[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?", label)
        for label in name.split(".")
    ):
        raise ValueError("invalid hostname")
    return "dns"


def normalize_url(target):
    if any(c.isspace() or ord(c) < 32 or c in "\\\x7f" for c in target):
        raise ValueError("invalid URL character")
    url = target if "://" in target else "https://" + target
    parts = urlsplit(url)
    if parts.scheme not in ("http", "https") or not parts.hostname:
        raise ValueError("expected an HTTP(S) URL with a host")
    if "@" in parts.netloc or parts.netloc.endswith(":") or parts.port == 0:
        raise ValueError("credentials or invalid port in URL")
    if parts.netloc.startswith("[") and not re.fullmatch(r"\[[^\]]+\](?::[0-9]+)?", parts.netloc):
        raise ValueError("invalid IPv6 authority")
    host_kind(parts.hostname)
    print(url)


def security_txt(body):
    labels = ("Contact", "Expires", "Encryption", "Acknowledgments",
              "Preferred-Languages", "Canonical", "Policy", "Hiring")
    fields = {label.lower(): [] for label in labels}
    for line in body.splitlines():
        if line.startswith("-----BEGIN PGP SIGNATURE-----"):
            break
        key, _, value = line.partition(":")
        if key.lower() in fields and value.strip():
            fields[key.lower()].append(value.strip())
    if not fields["contact"] or not all(
        re.fullmatch(r"[a-zA-Z][a-zA-Z0-9+.-]*:\S+", uri) for uri in fields["contact"]
    ):
        raise ValueError("missing or malformed Contact URI")
    if len(fields["expires"]) != 1:
        raise ValueError("expected exactly one Expires field")
    stamp = fields["expires"][0]
    if not re.fullmatch(r"\d{4}-\d\d-\d\d[Tt]\d\d:\d\d:\d\d(?:\.\d+)?(?:[Zz]|[+-]\d\d:\d\d)", stamp):
        raise ValueError("invalid Expires timestamp")
    expires = datetime.fromisoformat(stamp.upper().replace("Z", "+00:00"))
    expired = expires <= datetime.now(timezone.utc)
    if expired:
        fields["expires"][0] += " (expired)"
    for label in labels:
        for value in fields[label.lower()]:
            print(f"{label:<20} {value}")
    if expired:
        sys.exit(1)


def inspect_jwt(raw):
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

    for claim in ("iat", "nbf", "exp"):
        if claim in payload:
            value = payload[claim]
            if type(value) not in (int, float) or (isinstance(value, float) and not math.isfinite(value)):
                sys.exit(f"jwt-inspect: {claim} must be a finite numeric timestamp")

    print("Signature not verified")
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


if __name__ == "__main__":
    try:
        if sys.argv[1] == "jwt":
            inspect_jwt(sys.stdin.read().strip())
        elif sys.argv[1] == "url":
            normalize_url(sys.stdin.read())
        elif sys.argv[1] == "host":
            print(host_kind(sys.argv[2]))
        elif sys.argv[1] == "security-txt":
            security_txt(sys.stdin.read())
    except ValueError as error:
        sys.exit(f"{sys.argv[1]}: {error}")
