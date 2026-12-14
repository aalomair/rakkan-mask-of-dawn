import sys
from PIL import Image
src = sys.argv[1]
im = Image.open(src)
boxes = sys.argv[2:]
for i in range(0, len(boxes), 2):
    name = boxes[i]
    box = tuple(int(v) for v in boxes[i + 1].split(","))
    im.crop(box).save(name)
    print("saved", name, box)
