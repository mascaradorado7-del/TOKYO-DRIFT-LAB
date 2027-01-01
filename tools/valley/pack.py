import numpy as np,struct
from PIL import Image
for i,name in enumerate(['paint','orm','normal']):
 t=Image.open('car'+str(i)).convert('RGB')
 t.thumbnail((2048,2048),Image.Resampling.LANCZOS)
 t.save('gt-'+name+'.jpg',quality=[96,93,96][i],subsampling=0)
pos=np.fromfile('car3','<f4').reshape(-1,3)
norm=np.fromfile('car4','i1').reshape(-1,4)
uv=np.fromfile('car5','<f4').reshape(-1,2)
# Split triangles at wheel regions before remapping, so no vertex is shared
# between rotating rims and the static shell. Source axis X becomes local Z.
for lod in range(5):
 idx=np.fromfile('clean'+str(lod),'<u4').reshape(-1,3)
 x,y,z=pos[idx].mean(1).T
 wheel=(np.hypot(x-np.where(x<0,-.295,.269),y+.070)<.070)&(abs(z)>.149)
 tag=np.where(wheel,np.where(x<0,2,1),0)
 ids,ix=np.unique((idx+tag[:,None]*len(pos)).ravel(),return_inverse=True)
 part=ids//len(pos);ids%=len(pos)
 x,y,z=pos[ids].T
 xyz=np.array([-z*4.46,(y+.14)*4.98,(x+.013)*(2.76/.564)],'<f4').T.copy()
 for k,c in [(1,.269),(2,-.295)]:
  m=part==k
  xyz[m,1]=.367+(y[m]+.070)*5.21
  xyz[m,2]=(1.38 if k==1 else -1.38)+(x[m]-c)*5.21
 normals=norm[ids][:,[2,1,0,3]].copy()
 normals[:,0]*=-1;normals[:,3]=part
 with open('gt'+str(lod)+'.bin','wb') as f:
  f.write(struct.pack('<I',len(ids)));xyz.tofile(f);normals.tofile(f);np.round(uv[ids]*65535).astype('<u2').tofile(f);ix.astype('<u4').tofile(f)
 print(lod,len(ids),len(idx),np.bincount(part))
open('sakura.bin','wb').write(b''.join(open('tree'+str(i),'rb').read() for i in range(3)))
from PIL import Image,ImageDraw
import numpy as np
p=np.fromfile('tree0','f').reshape(-1,3)
i=np.fromfile('tree2','<u2').reshape(-1,3)
n=np.fromfile('tree1','f').reshape(-1,3)
im=Image.new('RGBA',(512,512));d=ImageDraw.Draw(im)
for t in i[p[i].mean(1)[:,2].argsort()]:
 x,y,z=p[t].mean(0)
 lit=.74+.23*abs(n[t].mean(0)[1])+.11*np.sin(123*x+178*y+132*z)
 c=np.array([93,55,47] if y<.24 else [255,155+70*(y-.4),196+55*(y-.4)])*lit
 d.polygon([(int(256+a*510),int(511-b*510))for a,b,_ in p[t]],fill=tuple(np.clip(c,0,255).astype(int)))
im.save('sakura.png')
