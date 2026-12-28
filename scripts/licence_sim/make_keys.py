#!/usr/bin/env python3
"""Licence simulation keygen for File Florist (no external deps).

Generates an Ed25519 keypair, prints the public key in the app's base64URL
form (the exact string to patch into the binary in place of the original
43-char constant), and one FF1- licence key signed with the private half —
the exact format the app's Licence.read(_:publicKey:) verifies:
    FF1-<b64url payload>.<b64url signature>
payload = JSONEncoder(.iso8601, .sortedKeys) of Licence{name,email,edition,issued}

Usage: make_keys.py [--name NAME] [--email EMAIL] [--edition pro|family]
                    [--issued 2026-01-01T00:00:00Z]
"""
import argparse
import base64
import hashlib
import json
import os

# ---------------- RFC 8032: Ed25519 (deterministic, pure python) ----------------
P = 2 ** 255 - 19
L = 2 ** 252 + 27742317777372353535851937790883648493
D = -121665 * pow(121666, P - 2, P) % P
I = pow(2, (P - 1) // 4, P)


def sha512(s):
    return hashlib.sha512(s).digest()


def inv(x):
    return pow(x, P - 2, P)


def xrecover(y):
    xx = (y * y - 1) * inv(D * y * y + 1)
    x = pow(xx, (P + 3) // 8, P)
    if (x * x - xx) % P != 0:
        x = (x * I) % P
    if x % 2 != 0:
        x = P - x
    return x


By = 4 * inv(5) % P
Bx = xrecover(By)
B = (Bx % P, By % P, 1, (Bx * By) % P)  # extended coords


def edwards_add(p, q):
    x1, y1, z1, t1 = p
    x2, y2, z2, t2 = q
    a = (y1 - x1) * (y2 - x2) % P
    b = (y1 + x1) * (y2 + x2) % P
    c = t1 * 2 * D * t2 % P
    dd = z1 * 2 * z2 % P
    e, f, g, h = b - a, dd - c, dd + c, b + a
    return (e * f % P, g * h % P, f * g % P, e * h % P)


def scalarmult(p, e):
    q = (0, 1, 1, 0)
    while e > 0:
        if e & 1:
            q = edwards_add(q, p)
        p = edwards_add(p, p)
        e >>= 1
    return q


def encodeint(y):
    return y.to_bytes(32, "little")


def encodepoint(p):
    x, y, z, t = p
    zi = inv(z)
    x = x * zi % P
    y = y * zi % P
    return (y | ((x & 1) << 255)).to_bytes(32, "little")


def Hint(m):
    h = sha512(m)
    return int.from_bytes(h, "little")


def secret_expand(sk):
    h = sha512(sk)
    a = int.from_bytes(h[:32], "little")
    a &= (1 << 254) - 8      # clear bits 0..2 and bit 255
    a |= (1 << 254)          # set bit 254
    return a, h[32:]


def publickey(sk):
    a, _ = secret_expand(sk)
    return encodepoint(scalarmult(B, a))


def signature(m, sk, pk):
    a, prefix = secret_expand(sk)
    r = int.from_bytes(sha512(prefix + m), "little") % L
    rr = encodepoint(scalarmult(B, r))
    k = int.from_bytes(sha512(rr + pk + m), "little") % L
    s = (r + k * a) % L
    return rr + encodeint(s)


# ---------------- the app's exact base64URL form ----------------
def b64url(data: bytes) -> str:
    return base64.b64encode(data).decode().replace("+", "-").replace("/", "_").replace("=", "")


def make_payload(name: str, email: str, edition: str, issued: str) -> bytes:
    """Licence JSON, byte-identical to JSONEncoder(.iso8601, .sortedKeys)."""
    doc = {
        "edition": edition,
        "email": email,
        "issued": issued,
        "name": name,
    }
    return json.dumps(doc, separators=(",", ":"), sort_keys=True).encode()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--name", default="Test User")
    ap.add_argument("--email", default="test@example.com")
    ap.add_argument("--edition", default="pro", choices=["pro", "family"])
    ap.add_argument("--issued", default="2026-01-01T09:00:00Z")
    ap.add_argument("--seed", default=None, help="hex seed for deterministic keys (64 hex chars)")
    args = ap.parse_args()

    if args.seed:
        sk = bytes.fromhex(args.seed)
    else:
        sk = os.urandom(32)
    pk = publickey(sk)

    payload = make_payload(args.name, args.email, args.edition, args.issued)
    sig = signature(payload, sk, pk)
    key = "FF1-" + b64url(payload) + "." + b64url(sig)

    out = {
        "private_seed_hex": sk.hex(),
        "public_key_hex": pk.hex(),
        "public_key_b64url": b64url(pk),   # 43 chars — replaces the embedded constant
        "licence_key": key,
        "payload_json": payload.decode(),
    }
    print(json.dumps(out, indent=2))


if __name__ == "__main__":
    main()
