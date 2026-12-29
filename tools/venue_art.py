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
