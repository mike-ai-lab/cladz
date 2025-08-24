from PIL import Image
import numpy as np
import sys

path = sys.argv[1]
img = Image.open(path)
arr = np.array(img)

print(f"Image size: {img.size}")
print(f"Mode: {img.mode}")
print("Average color (RGB):", arr.mean(axis=(0, 1)))
