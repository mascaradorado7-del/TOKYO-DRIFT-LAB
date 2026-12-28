"""Original typography atlas. Regenerate with Pillow and Debian fonts-noto-cjk."""
from pathlib import Path
from PIL import Image, ImageFont, ImageDraw
from functools import lru_cache
out=Path(__file__).resolve().parents[1]/'maps'/'tokyo'
# Square cells: first 32 horizontal, last 32 vertical. Typeface outlines only.
words=[
('海原','KAIHARA • FUEL'),('暁工房','AKATSUKI  /  MOTORS'),('東都自動車','TOTO MOTOR CO.'),('夜風','YOKAZE   /   WEAR'),
('交番','KOBAN  •  POLICE'),('中央倉庫','CENTRAL DEPOT'),('南埠頭','SOUTH PIER'),('青葉荘','AOBA  01'),
('三日月','MIKAZUKI  /  24H'),('雷門','RAI  •  GATE'),('回転寿司','SUSHI   /   2F'),('光電気','HIKARI    DIGITAL'),
('ラーメン','NOODLE CLUB'),('未来都市','MIRAI CITY'),('花鳥風月','KACHO FUGETSU'),('入場口','ENTRANCE'),
('電脳街','TECH DISTRICT'),('中古市場','SECOND HAND'),('超特急','EXPRESS'),('鍵屋','KEYS   +   SERVICE'),
('東京湾','TOKYO BAY'),('桜通り','SAKURA AVE.'),('たこ焼き','TAKOYAKI'),('銀河','GALAXY  /  3F'),
('旅館','INN  •  OPEN'),('南風公園','SOUTH PARK'),('営業中','OPEN   24 / 7'),('月光','GEKKO  STUDIO'),
('駐車場','P   /   PARKING'),('北区','NORTH WARD'),('三葉台','MITSUBA'),('有明','ARIAKE')]
pal=[('#043345','#00efd6'),('#331325','#ff354b'),('#132444','#34adff'),('#300b35','#ff3dc6'),
('#151e42','#3a73ff'),('#272538','#ffb326'),('#0a1c37','#fd5c22'),('#061e32','#63dced'),
('#0b3546','#40dfb9'),('#401129','#fc335e'),('#692054','#ff85f0'),('#1b2143','#6decff')]
@lru_cache(None)
def font(s):
    return ImageFont.truetype('/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc',s,index=0)
im=Image.new('RGB',(2048,2048))
def fit(d,r,text,col):
    x,y,w,h=r
    a,b,c,e=d.textbbox((0,0),text,font=font(100))
    f=font(max(5,int(99*min(w/(c-a),h/(e-b)))))
    a,b,c,e=d.textbbox((0,0),text,font=f)
    d.text((x+(w-c-a)/2,y+(h-b-e)/2),text,font=f,fill=col)
for i in range(64):
    j=i%32
    jp,en=words[j]
    dark,bright=pal[(j if j<12 else j*7+3)%len(pal)]
    vert=i>=32
    w,h=(192,768) if vert else (512,192)
    s=Image.new('RGB',(w,h),dark)
    d=ImageDraw.Draw(s)
    if vert:
        d.rounded_rectangle((9,9,w-10,h-10),20,outline=bright,width=9)
        d.line((36,82,156,82),bright,width=3)
        fit(d,(32,22,126,45),('%02d'%j)+' F',bright)
        for k,ch in enumerate(jp):
            fit(d,(23,104+int(k*547/len(jp)),146,int(530/len(jp))),ch,'#faffff')
        for k in range(3):
            d.polygon([(42+38*k,694),(61+38*k,694),(51+38*k,726),(32+38*k,726)],bright)
    else:
        if j%3==1:
            d.rectangle((3,4,508,188),bright)
            d.rectangle((8,9,503,183),dark)
            d.line((24,137,488,137),bright,width=4)
        elif j%3==2:
            d.rectangle((0,0,512,191),bright)
            d.rectangle((0,137,512,191),dark)
        else:
            d.rectangle((0,0,512,10),bright)
            d.rectangle((0,180,512,192),bright)
            d.ellipse((20,29,115,124),outline=bright,width=9)
            d.ellipse((48,57,87,96),fill='#eafff9')
        skip=120 if j%3==0 else 7
        fit(d,(skip,20,500-skip,107),jp,dark if j%3==2 else '#fffaf3')
        fit(d,(25,146,462,29),en,bright)
    im.paste(s.resize((256,256),Image.Resampling.LANCZOS),((i%8)*256,(i//8)*256))
im.save(out/'signs.png',optimize=True)
