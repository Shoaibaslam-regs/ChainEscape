# raw 16-bit rgba -> png, and a sheet:  png.py W a.raw a.png ...
import sys
from PIL import Image
import struct,array
W=int(sys.argv[1])
for r,o in zip(sys.argv[2::2],sys.argv[3::2]):
    a=array.array("H",open(r,"rb").read()); Image.frombytes("RGBA",(W,W),bytes(x>>8 for x in a)).save(o)
