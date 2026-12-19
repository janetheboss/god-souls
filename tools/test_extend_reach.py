"""Self-check for extend_reach: the tip moves out by e, the head keeps its shape, the hero stays centred."""
import numpy as np
from PIL import Image
from extend_reach import extend, forward

a = np.zeros((100, 120, 4), np.uint8)
a[20:100, 50:70] = 255          # hero body, centred at x=60
a[48:52, 70:110] = 255          # shaft
a[40:60, 110:118] = 255         # head
out = np.array(extend(Image.fromarray(a), 30, 12.0))
assert out.shape == (100, 180, 4)
assert forward(out) == forward(a) + 30, (forward(out), forward(a))
assert (out[:, 30 + 50:30 + 70, 3] == a[:, 50:70, 3]).all()           # body untouched, still centred
assert (out[:, 60 + 110:60 + 118, 3] == a[:, 110:118, 3]).all()       # head untouched, moved out by 30
assert out[50, 100:170, 3].all() and not out[45, 100:165, 3].any()    # shaft stretched, stays thin
print("ok")
