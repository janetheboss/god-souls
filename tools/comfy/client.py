"""Minimal ComfyUI client (localhost only). Usage:
  python tools/comfy/client.py workflow_api.json out.png "prompt text" [seed]
The workflow is a ComfyUI 'Save (API Format)' export. Any node input whose string value is exactly
"{{prompt}}" gets the prompt text and any numeric input named 'seed' gets the seed. The first image
the run saves is written to out.png. Only talks to the server in COMFY_URL (default http://127.0.0.1:8188).
"""
import json, os, sys, time, urllib.parse, urllib.request

URL = os.environ.get("COMFY_URL", "http://127.0.0.1:8188")
assert URL.startswith(("http://127.0.0.1", "http://localhost")), "refusing non-local ComfyUI URL"

def _post(path, data):
    req = urllib.request.Request(URL + path, json.dumps(data).encode(), {"Content-Type": "application/json"})
    return json.load(urllib.request.urlopen(req, timeout=30))

def generate(workflow_path, out_path, prompt, seed=None, timeout=600):
    wf = json.load(open(workflow_path, encoding="utf-8"))
    for node in wf.values():
        for k, v in node["inputs"].items():
            if v == "{{prompt}}":
                node["inputs"][k] = prompt
            elif k == "seed" and seed is not None:
                node["inputs"][k] = int(seed)
    pid = _post("/prompt", {"prompt": wf})["prompt_id"]
    t0 = time.time()
    while time.time() - t0 < timeout:
        hist = json.load(urllib.request.urlopen(f"{URL}/history/{pid}", timeout=30))
        if pid in hist:
            for out in hist[pid]["outputs"].values():
                for img in out.get("images", []):
                    q = urllib.parse.urlencode({"filename": img["filename"], "subfolder": img["subfolder"], "type": img["type"]})
                    open(out_path, "wb").write(urllib.request.urlopen(f"{URL}/view?{q}", timeout=60).read())
                    return out_path
            raise RuntimeError("run finished without an image")
        time.sleep(1.0)
    raise TimeoutError("ComfyUI run timed out")

if __name__ == "__main__":
    a = sys.argv
    print(generate(a[1], a[2], a[3], a[4] if len(a) > 4 else None))
