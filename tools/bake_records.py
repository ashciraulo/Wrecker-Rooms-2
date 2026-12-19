"""Draw original stationery at twice viewport resolution. Run from project root."""
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import numpy as np
import random
from pathlib import Path

root = Path("assets/records")
W,H = 640,444
S=2
rng=random.Random(417)
noise=np.random.default_rng(758)
ink="#37362d"
red="#982d21"
def xy(points):
    return [(round(x*S),round(y*S)) for x,y in points]
def rect(x,y,w,h,c):
    d.rectangle(xy([(x,y),(x+w,y+h)]),fill=c)
def oval(x,y,r,c):
    d.ellipse(xy([(x-r,y-r),(x+r,y+r)]),fill=c)
def line(p,c=ink,w=1):
    d.line(xy(p),fill=c,width=round(S*w))
def poly(p,c):
    d.polygon(xy(p),fill=c)
def text(x,y,t,size=11,c=ink,f="oswald"):
    d.text((x*S,y*S),t,font=ImageFont.truetype(str(root/(f+".ttf")),size*S),fill=c,anchor="lt")
def new():
    global im,d
    im=Image.new("RGBA",(W*S,H*S))
    d=ImageDraw.Draw(im)
def fade(name,amount=1):
    a=np.asarray(im).astype('float32')
    v,u=a.shape[:2]
    grain=noise.normal(0,9,(v,u))
    for n,depth in [(6,6),(23,4),(88,4),(230,6)]:
        grain+=np.array(Image.fromarray(noise.normal(0,depth,(n,n)).astype('float32')).resize((u,v),3))
    mask=im.getchannel('A')
    for blur,k in [(4,.12),(32,.25)]:
        grain-=k*(255-np.asarray(mask.filter(ImageFilter.GaussianBlur(blur))))
    a[:,:,:3]+=amount*grain[:,:,None]
    Image.fromarray(a.clip(0,255).astype('uint8')).resize((W,H),Image.Resampling.LANCZOS).save(root/(name+".png"))
def stamp(x,y,t,angle,c):
    label=Image.new("RGBA",(276,86))
    b=ImageDraw.Draw(label)
    b.rounded_rectangle((2,2,271,81),radius=6,outline=c,width=5)
    b.rectangle((10,10,263,73),outline=c,width=2)
    b.text((137,40),t,font=ImageFont.truetype(str(root/'oswald.ttf'),42),anchor='mm',fill=c)
    a=np.array(label)
    a[:,:,3]=(a[:,:,3]*noise.uniform(.43,1,a.shape[:2])*(noise.random(a.shape[:2])>.09)).astype('uint8')
    mark=Image.fromarray(a).rotate(angle,expand=True,resample=3)
    im.alpha_composite(mark,(x*S-mark.width//2,y*S-mark.height//2))
new()
for i in range(3):
    x=45+145*i
    poly([(x-10,40),(x+2,9),(x+7,6),(x+124,6),(x+130,10),(x+141,40)],["#75b6ae","#d9b376","#b97350"][i])
    line([(x+6,9),(x+124,9)],"#eddaa790",.5)
rect(7,36,626,400,"#523720")
rect(10,36,620,395,"#a16e36")
rect(14,41,612,384,"#714321")
for i in range(14):
    x=25+i*8
    poly([(x,389),(x+4,389),(x+10,382),(x+6,382)],"#513a27")
rect(16,388,607,41,"#262622")
line([(20,390),(620,390)],"#bb9048")
for x in (27,612):
    oval(x,408,6,'#15140e')
    oval(x,407,5,'#927959')
    oval(x,406,4,'#bca980')
    line([(x-3,409),(x+3,405)],"#352a1c",2)
for x in [139,485]:
    line([(x,395),(x,421)],'#856e4c')
for j in range(4):
    dx=rng.uniform(-4,4)
    poly([(22+dx,53+j),(610,43+j),(620-dx,382),(22,387-j)],['#35271b','#a28c60','#776342','#3b3325'][j])
for i in range(2600):
    x,y=rng.randint(18,620),rng.randint(391,426)
    rect(x,y,rng.uniform(.1,2),.3,rng.choice(['#473d2c','#18160f']))
fade("folder")
for serial,mode in enumerate([0]*8+[1,2,3]):
    new()
    card,letter,pa,edited=[mode==i for i in range(4)]
    colour=['#e5d4a9','#ece1bf','#d2d5bf','#e9cabc'][mode]
    edge=[(22,51),(596,51),(617,72),(617,380),(22,380)]
    if letter:
        edge=[(27,51)]+[(x,51+rng.uniform(-2,2)) for x in range(29,615,3)]+[(616,378),(26,380)]
    poly(edge,colour)
    for y in range(67,380,19):
        oval(35,y,4.3,'#fff0cc')
        oval(35,y-.6,4.1,'#695437')
        oval(35,y,3.7,(0,0,0,0))
    line([(49,52),(49,379)],'#a69172',.5)
    if card or pa:
        for y in range(56,378,6):
            rect(53,y,.5,2.5,'#837452')
    # Carbon imprint, margin and ruled writing area.
    for y in range(159,310,24 if not pa else 21):
        line([(55,y),(603,y)],'#79939a' if not edited else '#b59383',.5)
    if letter:
        line([(82,129),(82,367)],'#be705d')
        for y in [327,351]:
            line([(55,y),(603,y)],'#8f9d99',.5)
    elif not pa:
        for x in [67,70]:
            line([(x,129),(x,309)],'#b26d59',.5)
    if card:
        line([(56,310),(601,310)],'#a96249')
        line([(56,312),(601,312)],'#a96249',.5)
        line([(67,337),(74,340),(87,330)],red,2)
    # Department crest with a cut-out industrial W.
    poly([(68,73),(111,73),(111,104),(90,117),(68,104)],ink)
    poly([(72,79),(79,79),(82,95),(87,83),(92,83),(96,95),(101,79),(107,79),(100,102),(93,105),(89,94),(86,105),(79,102)],colour)
    text(123,69,["WRECKER ROOMS    /    PAYROLL    •    R. BELL","WASH BAY    /    LOST PROPERTY","INTERCOM    /    TRANSCRIPT","PROPRIETOR    /    FILE COPY"][mode],11)
    line([(64,125),(600,125)],ink,2)
    line([(64,129),(600,129)],ink,.5)
    if card:
        for x in (408,501,594):
            line([(x,66),(x,116)],ink,.8)
        for y in (66,84,116):
            line([(408,y),(594,y)],ink,.8)
        text(448,69,'IN',10)
        text(544,69,'IN',10)
        text(333,69,"NO.  0%d / 08" % (serial+1),10,ink,'special-elite')
        for j in range(8):
            rect(333+7*j,87,4,9,ink if j==serial else '#b7a681')
        text(419,91,'07:58',22,red,'special-elite')
        text(513,91,'07:58',22,red,'special-elite')
    else:
        stamp(504,92,['','FOUND','PA LOG','REVISED'][mode],-6 if letter else 6,red if not pa else '#254452')
    # Fold ridges, paper fibres, grease and the edge of a mug ring.
    overlay=Image.new("RGBA",im.size)
    d=ImageDraw.Draw(overlay)
    for x in [[341,280,260,460,130,310,180,388,354,367,380][serial]]:
        for i,c in [(-4,'#69553414'),(0,'#5c3d201e'),(2,'#fff8db70')]:
            line([(x+i,51),(x+i+5,200),(x+i-3,379)],c,1.5)
    cx,cy=[(590,289),(552,330),(45,161),(599,151)][mode]
    if card:
        cx,cy=[(590,289),(88,101),(712,250),(115,353),(604,114),(558,383),(39,239),(477,29)][serial]
    for i in range(2800):
        a=rng.uniform(0,6.28)
        r=rng.gauss(61,1.7)
        oval(cx+r*np.cos(a),cy+r*np.sin(a),rng.uniform(.3,1.4),'#6e3d142c')
    for i in range(650):
        x,y=rng.choice([rng.gauss(42,16),rng.gauss(601,13)]),rng.randint(50,380)
        oval(x,y,rng.expovariate(1.25),'#61371645')
    overlay.putalpha(Image.fromarray(np.minimum(np.asarray(overlay.getchannel('A')),np.asarray(im.getchannel('A')))))
    im.alpha_composite(overlay)
    d=ImageDraw.Draw(im)
    if card:
        # Blue index flag echoes the tabs on the physical collectables.
        poly([(553,43),(591,42),(592,62),(554,64)],'#68b8b1')
    if letter:
        poly([(245,45),(356,41),(354,66),(246,70)],'#cbb67c')
    fade("clock%d"%serial if card and serial else ["clock","letter","log","revision"][mode])
# Small pieces of evidence tucked between the slip and the blue copy.
for i,(title,code,stock) in enumerate([
        ("CITY BUS","SINGLE   07:58","#dbab75"), ("YARD   /   CRANE","HOLD    0417","#d3b47a"),
        ("SALES   •   LOT","0417","#b5c7ba"),("WASH   /   TAG","MISSING","#e4d6ac"),
        ("NIGHT ROLL","0417    P","#cca595"),("PAYROLL","- 00:30","#e5c98a"),
        ("BOILER   •   W/O","NO FAULT","#acc5ca"),("TIME OFFICE","OUT","#c4ba8f")]):
    new()
    rect(3,5,140,37,"#2e190a70")
    rect(2,2,140,37,stock)
    rect(2,2,22,37,red if i%2==0 else ink)
    for x in [2,142]:
        for y in range(3,40,5):
            oval(x,y,1.4,(0,0,0,0))
    oval(13,20,4,(0,0,0,0))
    for y in range(4,38,4):
        rect(120,y,1,2,ink)
    text(31,5,title,9)
    text(30,19,code,11 if len(code)>10 else 13,red if i in [3,5,7] else ink,'special-elite')
    for j in range(6):
        rect(124+j*2,6,rng.choice([.5,1]),28,ink)
    if i==3:
        line([(27,29),(108,21)],red,1.5)
    im=im.crop((0,0,146*S,44*S))
    W,H=146,44
    fade("stub%d"%i)
    W,H=640,444
