from PIL import Image,ImageDraw,ImageFilter,ImageFont; import numpy as np, glob, os
F='/home/claude/icons/fin/'; O='/home/claude/icons/out/'
def cut(p,px=8):
    a=Image.open(p).convert('RGBA'); al=a.split()[3]; pad=Image.new('RGBA',(a.width+60,a.height+60)); pad.alpha_composite(a,(30,30)); al=pad.split()[3]; ol=al.filter(ImageFilter.MaxFilter(px*2+1)).filter(ImageFilter.GaussianBlur(1.3)); b=Image.new('RGBA',pad.size,(38,22,10,255)); b.putalpha(ol); b.alpha_composite(pad); return b.crop(b.getbbox())
for k in('Camel','Boot','Clover'):
    im=cut(O+k+'.png',9); s=max(im.size)+16; q=Image.new('RGBA',(s,s)); q.alpha_composite(im,((s-im.width)//2,(s-im.height)//2)); q.resize((512,512),Image.LANCZOS).save(f'/mnt/user-data/outputs/teleporter/Icon_{k}.png')
fonts=[f for f in glob.glob('/usr/share/fonts/**/*',recursive=True)+glob.glob('/usr/local/lib/python3*/dist-packages/**/*.ttf',recursive=True) if f.lower().endswith(('.ttf','.otf'))]
pick=[f for f in fonts if any(k in f.lower() for k in('fredoka','baloo','lilita','poppins-black','nunito-black','montserrat-black','rubik'))] or [f for f in fonts if 'Bold' in f and 'Sans' in f]; font=pick[0]; print(font)
def badge(name,art,c1,c2,label=None,scale=.70,dy=0):
    S=1024; yy,xx=np.mgrid[0:S,0:S]; r=np.hypot(xx-512,yy-512)/512; g=np.clip(1-r*1.05,0,1)[...,None]
    a=np.array(c2)*(1-g)+np.array(c1)*g; ang=np.arctan2(yy-512,xx-512); ray=((np.sin(ang*12)>0)*1.0)[...,None]; a=a*(1+.10*ray*(1-np.clip(r-.2,0,1)[...,None])); im=Image.fromarray(np.clip(a,0,255).astype(np.uint8)).convert('RGBA')
    d=ImageDraw.Draw(im); 
    for w,rad,col in((34,500,(74,40,12)),(24,494,(240,184,64)),(6,470,(120,70,18))): d.ellipse([512-rad,512-rad,512+rad,512+rad],outline=col,width=w)
    A=art if isinstance(art,Image.Image) else Image.open(art).convert('RGBA'); A=A.crop(A.getbbox()); k=S*scale/max(A.size); A=A.resize((int(A.width*k),int(A.height*k)),Image.LANCZOS); x,y=(S-A.width)//2,(S-A.height)//2+dy
    sh=Image.new('RGBA',im.size); m=Image.new('RGBA',A.size,(20,10,0,130)); m.putalpha(A.split()[3].point(lambda v:v*130//255)); sh.alpha_composite(m,(x+10,y+26)); im.alpha_composite(sh.filter(ImageFilter.GaussianBlur(14))); im.alpha_composite(A,(x,y))
    if label:
        f=ImageFont.truetype(font,300); d=ImageDraw.Draw(im); d.text((512,800),label,font=f,anchor='mm',fill=(255,255,255),stroke_width=30,stroke_fill=(44,24,8))
    im.convert('RGB').resize((512,512),Image.LANCZOS).save(f'/mnt/user-data/outputs/pass_icons/{name}.png')
sand=((255,226,160),(222,140,58)); green=((150,240,150),(18,104,62)); blue=((150,226,255),(18,92,176)); gold=((255,240,150),(214,122,16)); night=((120,150,220),(26,34,86)); red=((255,196,140),(190,62,30))
badge('Camel',cut(O+'Camel.png',9),*sand,scale=.70); badge('Teleport Pass','/home/claude/tele/Icon_Handheld.png',*green,scale=.80); badge('Sprint Boost',cut(O+'Boot.png',9),*red,scale=.68)
badge('Thunder Cloud',F+'Thunderstorm.png',*night,scale=.70); badge('2x Gold',F+'Coin.png',*gold,label='2x',scale=.60,dy=-90); badge('2x Water',F+'Drop.png',*blue,label='2x',scale=.62,dy=-100); badge('Luck Boost',cut(O+'Clover.png',9),*green,scale=.68)
n=['Camel','Teleport Pass','Sprint Boost','Thunder Cloud','2x Gold','2x Water','Luck Boost']; W=Image.new('RGB',(4*300,600),(18,18,20))
for i,k in enumerate(n):
    a=Image.open(f'/mnt/user-data/outputs/pass_icons/{k}.png').resize((280,280)); m=Image.new('L',(280,280)); ImageDraw.Draw(m).ellipse([0,0,279,279],fill=255); W.paste(a,(10+i%4*300,10+i//4*300),m)
W.save('/home/claude/icons/passes_sheet.png')
