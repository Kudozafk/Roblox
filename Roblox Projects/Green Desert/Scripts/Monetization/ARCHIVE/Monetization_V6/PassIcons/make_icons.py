from PIL import Image,ImageDraw,ImageFilter
import numpy as np,math,os
S=2048; O='/mnt/user-data/outputs/FinalV1/pass_icons/'; os.makedirs(O,exist_ok=True)
R='/home/claude/roblox/Roblox Projects/Green Desert/'; T='/root/.claude/projects/-home-claude/b57c017f-2fc9-58df-a8b8-2f0003ae2f2a/tool-results/'
b=np.asarray(Image.open(T+'mcp-remote-devices-blob-1798865794523-arefza.jpg').convert('RGB')).astype(float)/255; w=np.asarray(Image.open(T+'mcp-remote-devices-blob-1798865796196-ypqtci.jpg').convert('RGB')).astype(float)/255
a=np.clip(1-(w-b).mean(2),0,1); a[a<.05]=0; c=np.clip(b/np.maximum(a[...,None],.05),0,1); cut=Image.fromarray((np.dstack([c,a])*255).astype(np.uint8),'RGBA')
def box(im): return im.crop(im.getchannel('A').point(lambda v:255 if v>20 else 0).getbbox())
jet=box(cut.crop((0,0,535,520))); staff=box(cut.crop((560,0,1040,530)))
I=lambda p:box(Image.open(R+p).convert('RGBA')); H='UI/HudIcons/CURRENT/HudIcons_V3/Icons/'
L=[('Aqua_Exo_Suit',I('Models/AquaExoSuit/CURRENT/AquaExoSuit_V1/Textures/Icon.png'),(70,175,255),(10,40,120),.96,.075),('Magic_Staff',staff,(110,240,215),(8,92,104),.86,0),('Jetpack',jet,(225,130,255),(85,25,150),.84,0),
('Infinite_Water',I(H+'Rocket.png'),(150,165,255),(52,48,170),.74,0),('Camel',I(H+'Camel.png'),(150,225,255),(35,120,195),.76,0),('Teleport_Pass',I('Models/ScarabTeleporter/CURRENT/ScarabTeleporter_V1/Textures/Icon.png'),(150,235,110),(24,110,40),.84,0),('Sprint_Boost',I(H+'Boot.png'),(255,225,90),(215,115,15),.72,0)]
yy,xx=np.mgrid[0:S,0:S]; r=np.hypot(xx-S/2,yy-S/2)/(S/2); th=np.arctan2(yy-S/2,xx-S/2); ray=((np.sin(th*12)>0).astype(float))
ims=[]
for n,im,hi,lo,k,dy in L:
    t=np.clip(r,0,1)[...,None]; g=np.array(hi)*(1-t)+np.array(lo)*t; g=g*(1-.0)+(255-g)*(ray*.16*np.clip(1.1-r,0,1))[...,None]; g=g+(255-g)*(np.clip(1-r/.55,0,1)**1.6*.55)[...,None]
    bg=Image.fromarray(np.clip(g,0,255).astype(np.uint8)).convert('RGBA'); d=ImageDraw.Draw(bg)
    d.ellipse((14,14,S-14,S-14),outline=(20,40,24,255),width=70); d.ellipse((62,62,S-62,S-62),outline=(125,240,90,255),width=34)
    m=S*k; f=min(m/im.width,m/im.height,(S*.90)/math.hypot(im.width,im.height)*1.08); p=im.resize((int(im.width*f),int(im.height*f)),Image.LANCZOS); x=(S-p.width)//2; y=int((S-p.height)/2+S*dy)
    sh=Image.new('RGBA',(S,S)); sh.paste((0,0,0,150),(x+14,y+34),p.getchannel('A').point(lambda v:int(v*.6))); bg=Image.alpha_composite(bg,sh.filter(ImageFilter.GaussianBlur(26))); q=Image.new('RGBA',(S,S)); q.paste(p,(x,y),p); bg=Image.alpha_composite(bg,q)
    d=ImageDraw.Draw(bg); d.ellipse((14,14,S-14,S-14),outline=(20,40,24,255),width=70) if n=='Aqua_Exo_Suit' else None; d.ellipse((62,62,S-62,S-62),outline=(125,240,90,255),width=34) if n=='Aqua_Exo_Suit' else None
    o=bg.convert('RGB').resize((512,512),Image.LANCZOS); o.save(O+n+'.png'); ims.append(o)
sheet=Image.new('RGB',(7*300,300),(24,26,30)); mk=Image.new('L',(290,290)); ImageDraw.Draw(mk).ellipse((0,0,289,289),fill=255)
for i,o in enumerate(ims): sheet.paste(o.resize((290,290)),(i*300+5,5),mk)
sheet.save('/tmp/claude-0/s/158557298287/scratchpad/ic.png')
