"""Interior finish for existing Tokyo addresses. Units in metres.

Add detail only after the road plan has been baked. The street seed and all
building positions remain independent of how many fittings we add here.
"""
from math import cos, sin, pi

def showroom(x, z, box, sign):
    # The display copy of a listed vehicle uses this side bay. Flush inlays
    # leave the real dealership test car and the centre of the doorway clear.
    floor, frame, satin, ice = '323e50', '141d2b', '97a8c1', 'b6f7ff'
    copper, white, teal = 'e2ab73', 'e7ffff', '20ebc3'
    cx, cz = x - 7.7, z - 1.4
    def ring(y, radius, width, thick, color, emissive=False):
        n=40
        for i in range(n):
            a=i*2*pi/n
            box(cx+sin(a)*radius, y, cz+cos(a)*radius,
                2*radius*sin(pi/n)*1.009, thick, width, color,
                3 if emissive else 0, 1.32, 2, angle=a)
    box(cx,.007,cz,9.6,.006,12.9,floor,4,0,1)
    ring(.012,3.08,.29,.006,frame)
    ring(.018,3.14,.036,.006,teal,True)
    ring(.019,2.98,.017,.006,white,True)
    ring(4.62,3.01,.23,.13,frame)
    ring(4.54,3.01,.16,.05,ice,True)
    for i in range(6):
        a=i*pi/3
        box(cx+sin(a)*3.01,5.33,cz+cos(a)*3.01,.047,1.43,.047,satin)
    # West fin wall and its illuminated ribbon. Slats continue on the north
    # reveal so the buyer sees highlights at both ends of the car.
    for i in range(30):
        zz=z-7.3+i*.47
        col=copper if i%5==0 else satin
        box(x-12.64,2.51,zz,.31,4.92,.105,col,0,0,2,angle=pi*.15)
    for height in [.17,4.69]:
        box(x-12.43,height,z-.42,.065,.055,14.1,ice,3,1.4,1)
    for i in range(15):
        xx=x-12.3+i*.47
        box(xx,2.36,z-7.64,.12,4.5,.3,satin,0,0,2,angle=-.42)
    box(cx,2.43,z-7.40,6.85,2.34,.18,frame)
    sign(cx,2.43,z-7.26,6.6,2.20,17)
    # Comparison and reception desk, outside all five vehicle start slots.
    box(x+9.65,.55,z-4.8,5.5,1.10,1.13,frame,5,0,1,True)
    box(x+9.65,1.13,z-4.8,5.7,.09,1.29,satin)
    box(x+9.65,.27,z-4.215,5.48,.036,.04,teal,3,1.6,2)
    for delta in [-1.65,1.65]:
        xx=x+9.65+delta
        box(xx,1.24,z-4.84,.08,.32,.07,satin)
        box(xx,1.52,z-4.8,.81,.45,.07,frame)
        box(xx,1.52,z-4.75,.75,.396,.025,'44a6d1',3,.6,2)
    for i in range(4):
        xx=x+6.1+i*1.71
        box(xx,2.37,z-7.7,1.46,4.2,.12,'1d2c3b',5,1)
        box(xx,4.19,z-7.604,1.17,.1,.07,ice,3,1.4)
        for j in range(3):
            box(xx,1.09+j*.96,z-7.555,1.18,.72,.15,
                ['cb354a','152952','f6f5ed','444952','156ae3'][(i+j*3)%5])
    for side in (-1,1):
        # Door frames facing the street, no opaque barrier across the lane.
        for i in range(3):
            xx=x+side*(7.63+i*1.1)
            box(xx,2.31,z+7.95,.09,4.62,.29,satin)
        box(x+side*8.9,4.75,z+7.97,4.2,.2,.51,frame)
        box(x+side*8.9,4.73,z+8.24,4.1,.078,.056,ice,3,1.46)
    # Painted lane guides for test departures.
    for side in (-1,1):
        for j in range(6):
            box(x+side*2.2,.019,z+6.1+j*1.4,.057,.007,.81,white,8)


def retail(x, z, box, sign, fashion):
    """Recessed shop fit-out. The four rack bases and till define the aisles."""
    ink, bronze, white = '182234', 'c08b60', 'e9fbff'
    a, b = ('f6399c', '56eaf9') if fashion else ('41f1c9', 'ffb257')
    ceil = 4.95 if fashion else 6.35
    box(x,.009,z,25.55,.009,15.54,'515568',10,0 if fashion else 1,1)
    box(x,1.023,z-5,7.03,.052,1.2,'917d72',7,0,1)
    box(x,.145,z-4.38,6.84,.027,.056,b,3,1.33,2)
    box(x+1,1.42,z-5,.085,.17,.12,ink,lod=2)
    box(x+1,1.61,z-4.944,.6,.356,.017,'137c96',3,.66,2)
    for i in range(3):
        box(x+.95,1.53+.063*i,z-4.93,.32+.055*i,.012,.013,white,3,1.,2)
    # Satin rails, corner posts and items below a shared glass cover.
    for d in (-1,1):
        box(x,1.344,z-5+d*.57,7,.028,.028,'83a8b7',lod=1)
        box(x+d*3.48,1.344,z-5,.028,.028,1.17,'83a8b7',lod=2)
        for edge in (-1,1):
            box(x+d*3.48,1.18,z-5+edge*.57,.03,.334,.03,ink,lod=2)
        for i in range(4):
            xx=x+d*(1.47+i*.459)
            col=('355bea','ce4473','ff5632','252d3f')[i]
            box(xx,1.068,z-4.92,.422,.047,.56,ink,lod=2)
            if fashion:
                box(xx,1.112,z-4.92,.334,.039,.155,white,lod=2)
                box(xx+.004,1.16,z-4.92,.314,.065,.14,col,lod=2)
                box(xx+.068,1.206,z-4.92,.18,.061,.14,col,lod=2)
                box(xx-.003,1.158,z-4.847,.077,.018,.012,white,lod=2,pitch=.37)
            else:
                box(xx,1.18,z-4.92,.35,.18,.42,col,lod=2)
            box(xx,1.1,z-4.696,.15,.019,.08,white,lod=2)
    # Backlit monogram and vertical timber battens behind the counter.
    box(x,3.13,z-7.751,6.94,2.17,.115,ink)
    for d in (-1,1):
        box(x,3.13+d*.963,z-7.652,6.68,.033,.072,b,3,1.37)
        for j in range(9):
            box(x+d*(3.61+j*.18),ceil*.46,z-7.68,.086,ceil*.916,.15,
                bronze if j%3 else '795348',7,0,2,angle=.12*d)
        box(x+d*5.32,2.24,z-7.58,.065,4.35,.22,a,3,2.1)
        # Ceiling suspension, two-tone aisle guides, recessed lights.
        box(x+d*2.23,.019,z+1.87,.027,.006,10.08,b,3,1.1,2)
        box(x+d*2.32,.018,z+1.87,.083,.006,10.08,ink,lod=2)
        box(x+d*2.23,ceil-.15,z,.18,.26,14.97,ink)
        box(x+d*2.23,ceil-.292,z,.041,.037,14.91,b,3,2.03)
        for j in range(8):
            box(x+d*(4.16+j*.89),ceil-.1,z,.14,.2,15.36,'664e52',7,0,2)
        for k in (-3,3):
            xx=x+d*7
            box(xx,.093,z+k,6.06,.059,1.345,a if d==1 else b,3,1.33,2)
            box(xx,ceil-.35,z+k,6.48,.19,1.56,ink,lod=2)
            for t in (-1,1):
                box(xx,ceil-.467,z+k+.66*t,6.27,.071,.085,white,3,1.7,1)
                if fashion:
                    box(xx+t*2.8,1.27,z+k,.117,1.83,.14,ink,lod=2)
                    box(xx+t*2.8,1.27,z+k+.077,.058,1.72,.022,b,3,1.5,2)
            if not fashion:
                box(xx,1.15,z+k,5.9,1.52,.068,ink,lod=1)
                for j in range(4):
                    yy=.68+.45*j
                    box(xx,yy,z+k,6,.037,1.19,ink,lod=1)
                    for t in (-1,1):
                        box(xx,yy,z+k+t*.59,5.88,.03,.019,white,3,1.08,2)
        # Shallow stock bays on the north wall, outside the visitor route.
        xx=x+d*9.
        box(xx,2.17,z-7.63,6.7,4.1,.34,ink,5,1.,1)
        for j in range(4):
            yy=.48+.81*j
            box(xx,yy,z-7.43,6.74,.068,.65,'4b4656',lod=2)
            box(xx,yy-.058,z-7.127,6.63,.037,.026,white,3,1.43,2)
            for i in range(8):
                palette=['293143','78869b','3a4985',a,'f2ca8c','deceb7',b,'252b3f']
                color=palette[(i+j*3+int(d))%8]
                box(xx-2.8+i*.8,yy+.24,z-7.37,.71,.4,.46,color,5,1.,2)
        box(xx,4.16,z-7.31,6.7,.065,.21,b,3,1.26)
        # Vertical display rails on the side walls.
        for k in range(4):
            zz=z-5.87+k*3.18
            col=a if (k%2) else b
            box(x+d*12.69,2.33,zz,.18,4.49,3.08,ink,5,1.,1)
            box(x+d*12.52,2.31,zz-1.46,.11,4.39,.066,col,3,1.8)
            if k%2:
                sign(x+d*12.49,2.31,zz,1.71,3.83,35 if fashion else 40,axis=-d*pi/2,lod=2)
            else:
                for j in range(11):
                    box(x+d*12.53,2.31,zz-1.17+j*.236,.26,4.36,.061,bronze,7,0,2,angle=.42)
        if fashion:
            for k in (3.25,6.82,10.34):
                box(x+d*k,1.84,z+7.91,.086,3.67,.176,ink)
            box(x+d*6.825,.092,z+7.94,7.12,.174,.164,ink)
            box(x+d*6.825,1.06,z+7.92,7.10,.025,.09,b,3,1.13)
            sign(x+d*11.68,2.31,z+8.14,1.24,3.92,35)
    if fashion:
        box(x,4.29,z+8.,20.84,1.32,.22,ink,5,0,1)
        box(x,3.68,z+8.18,20.81,.061,.19,a,3,1.74)
        box(x,3.74,z+7.85,20.81,.065,.16,b,3,1.5)
