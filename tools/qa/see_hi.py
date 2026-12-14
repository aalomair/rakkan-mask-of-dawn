#!/usr/bin/env python3
"""Higher-detail screenshot reviewer using Gemini 3.5 Flash (falls back to lite)."""
import base64, json, mimetypes, os, sys, urllib.request, urllib.error


def env_val(name):
    v = os.environ.get(name)
    if v:
        return v
    for line in open(os.path.expanduser("~/.hermes/.env")):
        line = line.strip()
        if line.startswith(name + "="):
            return line.split("=", 1)[1].strip().strip('"').strip("'")
    return None


def main():
    path = sys.argv[1]
    q = sys.argv[2] if len(sys.argv) > 2 else "Describe this screenshot in detail."
    key = env_val("GOOGLE_API_KEY")
    if not key:
        print("no GOOGLE_API_KEY"); sys.exit(1)
    data = base64.b64encode(open(path, "rb").read()).decode()
    mime = mimetypes.guess_type(path)[0] or "image/png"
    models = ["gemini-3.5-flash", "gemini-2.5-flash", "gemini-3.5-flash-lite"]
    for model in models:
        url = f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent?key={key}"
        body = {
            "contents": [{"parts": [{"text": q}, {"inline_data": {"mime_type": mime, "data": data}}]}],
            "generationConfig": {"temperature": 0.2, "maxOutputTokens": 1500, "thinkingConfig": {"thinkingBudget": 0}},
        }
        req = urllib.request.Request(url, data=json.dumps(body).encode(), headers={"Content-Type": "application/json"})
        try:
            with urllib.request.urlopen(req, timeout=150) as r:
                res = json.load(r)
            cand = res.get("candidates", [{}])[0]
            parts = cand.get("content", {}).get("parts", [])
            txt = "\n".join(p.get("text", "") for p in parts).strip()
            print(f"--- {model} ---")
            print(txt if txt else json.dumps(res)[:1000])
            return
        except Exception as e:
            try:
                detail = e.read().decode()[:200]
            except Exception:
                detail = str(e)
            print(f"[{model}] failed: {detail}", file=sys.stderr)
    sys.exit(1)


if __name__ == "__main__":
    main()
