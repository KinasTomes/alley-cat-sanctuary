"""Publish the exact CI artifact without changing experience visibility."""
import argparse
import hashlib
import http.client
import json
import os
from pathlib import Path
import re
import secrets
import time

PLACES = {"staging": 81253781283799, "production": 77002648338575}
# Studio baseline for both places. Review asset changes before advancing these.
BASELINE = ["b5e2ad6e932a1c1e1ab077747d3204cd663c9a32", "3bb72afdbc2c076fe75d78940ca8022cbf4127fe"]


def request(method, path, body=None, headers=None):
    conn = http.client.HTTPSConnection("apis.roblox.com", timeout=90)
    try:
        conn.request(method, "/assets/v1/" + path, body,
                     {"x-api-key": os.environ["ROBLOX_API_KEY"], **(headers or {})})
        response = conn.getresponse()
        if not 200 <= response.status < 300:
            raise SystemExit(f"Roblox {method} returned HTTP {response.status}. Check permissions and version history.")
        return json.loads(response.read())
    finally:
        conn.close()


def publish(place, data):
    boundary = secrets.token_hex(24)
    metadata = json.dumps({"assetId": place, "assetType": "Place", "published": True})
    body = (f'--{boundary}\r\nContent-Disposition: form-data; name="request"\r\n\r\n'
            f'{metadata}\r\n--{boundary}\r\n'
            'Content-Disposition: form-data; name="fileContent"; filename="Sanctuary.rbxl"\r\n'
            'Content-Type: application/octet-stream\r\n\r\n').encode() + data + f'\r\n--{boundary}--\r\n'.encode()
    result = request("PATCH", f"assets/{place}", body, {"Content-Type": f"multipart/form-data; boundary={boundary}"})
    path = result.get("path", "")
    if not re.fullmatch(r"operations/[a-zA-Z0-9_-]+", path):
        raise SystemExit("Unexpected operation path. Check Roblox version history.")
    print("Roblox operation:", path, flush=True)
    for _ in range(60):
        if result.get("error"):
            raise SystemExit("Roblox rejected the operation. Check Studio and asset permissions.")
        if result.get("done"):
            asset = result["response"]
            if asset.get("path") != f"assets/{place}" or asset.get("isPublished") is not True:
                raise SystemExit("Roblox did not confirm the requested publication.")
            return asset["revisionId"]
        time.sleep(3)
        result = request("GET", path)
    raise SystemExit("Operation pending. Check its status before retrying.")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("target", choices=PLACES)
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()
    folder = Path("dist")
    commit = (folder / "commit").read_text().strip()
    if not re.fullmatch("[0-9a-f]{40}", commit) or commit != (os.getenv("EXPECTED_COMMIT") or os.environ["GITHUB_SHA"]):
        raise SystemExit("Unexpected source commit")
    if (folder / "geometry").read_text().splitlines() != BASELINE:
        raise SystemExit("Assets/project changed. Review Studio-only objects per docs/deployment.md.")
    data = (folder / "Sanctuary.rbxl").read_bytes()
    digest = hashlib.sha256(data).hexdigest()
    if not data.startswith(b"<roblox!") or digest != (folder / "SHA256SUMS").read_text().split()[0]:
        raise SystemExit("Invalid build or checksum")
    place = PLACES[args.target]
    print(args.target, place, commit, digest, flush=True)
    if args.dry_run:
        return
    if not os.getenv("ROBLOX_API_KEY"):
        raise SystemExit(f"Missing ROBLOX_API_KEY in GitHub environment {args.target}. No upload attempted.")
    revision = publish(place, data)
    message = f"{args.target} · place {place} · revision {revision} · commit {commit} · SHA256 {digest}"
    print(message)
    if os.getenv("GITHUB_STEP_SUMMARY"):
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as summary:
            print(message, file=summary)


if __name__ == "__main__":
    main()
