"""Bake the original Aurora sky and analytical solar disk in log2 radiance."""
import numpy as np
from PIL import Image
w,h=1536,384
im=Image.open('assets/horizon.jpg').resize((w,h),Image.Resampling.LANCZOS)
v,u=np.mgrid[0:h,0:w]
theta=((u+.5)/w-.5)*2*np.pi
phi=(1-(v+.5)/h)*np.pi/2
sun=np.array([.894,.096,.438])
sun/=np.linalg.norm(sun)
dot=(np.cos(theta)*sun[0]+np.sin(theta)*sun[2])*np.cos(phi)+np.sin(phi)*sun[1]
src=(np.array(im)/255)**2.2
# Linear radiance in relative units. Sun radiance exceeds the display range.
L=src*1.28+(19*np.exp((dot-1)*16500)+.42*np.exp((dot-1)*105))[...,None]*np.array([1,.74,.45])
Image.fromarray(np.rint(np.log2(1+L*16)*25.5).clip(0,255).astype('uint8')).save('assets/sky-log.png')
