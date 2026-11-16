import os
import sys
from pathlib import Path
root = Path(os.environ.get('AI_STACK_ROOT', Path.home() / 'Documents/Codex/Apps/AIStack'))
sys.path.insert(0, str(root / 'repos/VoxCPM'))
import app
import voxcpm

def load_cpu_model(self):
    if self.voxcpm_model is None:
        self.voxcpm_model = voxcpm.VoxCPM.from_pretrained(
            self._model_id, device='cpu', optimize=False, load_denoiser=False
        )
    return self.voxcpm_model

app.VoxCPMDemo.get_or_load_voxcpm = load_cpu_model
app.run_demo(server_name='127.0.0.1', server_port=8808,
             model_id=str(root / 'models/VoxCPM2'), device='cpu')
