# ComfyUI setup (run these yourself, inside the project folder)

Everything installs into `tools/comfyui/` (git-ignored). Needs Python 3.10-3.12 and git.

```powershell
cd "D:\Demon's Wager\tools"
git clone https://github.com/comfyanonymous/ComfyUI comfyui
cd comfyui
python -m venv venv
.\venv\Scripts\python -m pip install torch torchvision --index-url https://download.pytorch.org/whl/cu124
.\venv\Scripts\python -m pip install -r requirements.txt
```

Then add models (you pick/download them; check each model page's licence):
- a Stable Diffusion 1.5 or SDXL pixel-art checkpoint or LoRA -> `tools/comfyui/models/checkpoints` (or `loras`)
- optional: a ControlNet (openpose) for hero pose frames -> `models/controlnet`
- optional: a background-removal custom node (e.g. rembg) -> `custom_nodes`

Start it (leave it running):

```powershell
cd "D:\Demon's Wager\tools\comfyui"
.\venv\Scripts\python main.py --listen 127.0.0.1 --port 8188
```

In the ComfyUI page build a txt2img workflow with `{{prompt}}` typed as the positive prompt text,
use "Save (API Format)" and put the file at `tools/comfy/workflow_api.json`. Tell me when it's running.
Test: `python tools/comfy/client.py tools/comfy/workflow_api.json art/_t.png "dark forest wolf, pixel art"`
