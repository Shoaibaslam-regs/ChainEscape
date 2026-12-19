import sys
from PIL import Image
f,w,h,o=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),sys.argv[4]
b=open(f,'rb').read();Image.frombytes('RGBA',(w,h),b[1::2]).save(o)
