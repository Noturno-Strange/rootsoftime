#!/usr/bin/env python3
"""Reusable FLUX.3 (flux-3-image-klein) generation helper for Roots of Time.

Calls the SAME NVIDIA FLUX genai API the `nvidia-flux` MCP wraps
(black-forest-labs/flux-3-image-klein), but with a long timeout because the
NVIDIA trial endpoint is congested (the MCP's own timeout is too short).

Usage:
  python3 gen.py <outname> <promptfile> [width] [height] [steps] [cfg]
  python3 gen.py <outname> - "inline prompt text" [width] [height] [steps] [cfg]

Saves to flux-images/mata/<outname>.jpg (or <outname>/ if a dir).
"""
import base64, json, os, sys, urllib.request, urllib.error, time

KEY = open(os.path.expanduser("~/.config/opencode/mcp/nvidia-flux/api-key")).read().strip()
ENDPOINT = "https://ai.api.nvidia.com/v1/genai/black-forest-labs/flux-3-image-klein"
TIMEOUT = int(os.environ.get("FLUX_TIMEOUT", "1800"))


def main():
    if len(sys.argv) < 3:
        print("usage: gen.py <outname> <promptfile|-> [w] [h] [steps] [cfg]")
        raise SystemExit(2)
    outname = sys.argv[1]
    src = sys.argv[2]
    width = int(sys.argv[3]) if len(sys.argv) > 3 and sys.argv[3] not in ("", "-") else 1024
    height = int(sys.argv[4]) if len(sys.argv) > 4 and sys.argv[4] not in ("", "-") else 576
    steps = int(sys.argv[5]) if len(sys.argv) > 5 and sys.argv[5] not in ("", "-") else 6
    cfg = float(sys.argv[6]) if len(sys.argv) > 6 and sys.argv[6] not in ("", "-") else 3.0

    if src == "-":
        prompt = " ".join(sys.argv[3:]).strip() if False else sys.argv[3]
    else:
        prompt = open(src, encoding="utf-8").read().strip()

    payload = {"prompt": prompt, "width": width, "height": height,
               "steps": steps, "cfg_scale": cfg}
    body = json.dumps(payload).encode("utf-8")
    t0 = time.time()
    req = urllib.request.Request(ENDPOINT, data=body, method="POST", headers={
        "Authorization": f"Bearer {KEY}", "Accept": "application/json",
        "Content-Type": "application/json", "User-Agent": "rot-orchestrator/1.0",
    })
    print(f"[{time.strftime('%H:%M:%S')}] POST {ENDPOINT}  {width}x{height} steps={steps} cfg={cfg}")
    try:
        with urllib.request.urlopen(req, timeout=TIMEOUT) as resp:
            raw = resp.read()
    except urllib.error.HTTPError as exc:
        detail = exc.read().decode("utf-8", "replace")[:400]
        print(f"HTTP {exc.code} after {time.time()-t0:.0f}s: {detail}")
        raise SystemExit(1)
    except Exception as exc:
        print(f"request failed after {time.time()-t0:.0f}s: {exc}")
        raise SystemExit(1)

    d = json.loads(raw)
    a = d.get("artifacts", [{}])[0]
    b = a.get("base64", "")
    if b.startswith("data:") and "," in b[:64]:
        b = b.split(",", 1)[1]
    if not b:
        print("NO-IMAGE; resp head:", json.dumps(d)[:500])
        raise SystemExit(1)
    data = base64.b64decode(b)
    out = os.path.join("flux-images", "mata", outname + ".jpg")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    open(out, "wb").write(data)
    print(f"[{time.strftime('%H:%M:%S')}] SAVED {out}  {a.get('width')}x{a.get('height')} "
          f"finishReason={a.get('finishReason')}  elapsed={time.time()-t0:.0f}s")


if __name__ == "__main__":
    main()
