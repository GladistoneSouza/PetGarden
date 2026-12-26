"""Mede as cores de uma foto do jogo: quanto é cinza, a força da cor (croma) e a luz.
Uso: python3 ferramentas/cores.py saida/atelie_moss_jogo.png saida/atelie_piso_jogo.png
Precisa de numpy, pillow e scikit-image. Só compare fotos com a mesma câmera e a mesma luz."""
import sys
import numpy as np
from PIL import Image
from skimage.color import rgb2lab
for path in sys.argv[1:]:
    lab = rgb2lab(np.asarray(Image.open(path).convert('RGB').resize((300, 300)))/255)
    force, light = np.hypot(lab[..., 1], lab[..., 2]), lab[..., 0]
    print(f'{path}: cinza {100*(force < 12).mean():.0f}%, croma {force.mean():.1f}, luz {light.mean():.1f}')
