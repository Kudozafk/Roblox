from PIL import Image,ImageDraw,ImageFont,ImageFilter
import sys
def cap(name,txt,size=92):
    W,H=1920,1080; f=ImageFont.truetype('fredoka.ttf',size); im=Image.new('RGBA',(W,H)); w=ImageDraw.Draw(im).textlength(txt,font=f); x=(W-w)/2; y=H-225
    sh=Image.new('RGBA',(W,H)); ImageDraw.Draw(sh).text((x,y+7),txt,font=f,fill=(10,35,15,215),stroke_width=9,stroke_fill=(10,35,15,215)); sh=sh.filter(ImageFilter.GaussianBlur(9)); im=Image.alpha_composite(im,sh)
    a=Image.new('RGBA',(W,H)); ImageDraw.Draw(a).text((x,y),txt,font=f,fill=(255,255,255,255),stroke_width=6,stroke_fill=(28,74,36,255)); im=Image.alpha_composite(im,a)
    im.save(name)
for i,t in enumerate(["Water the dry desert","Watch it come alive","Dig up lost artifacts","Survive the storms","Ride, hover and fly","Restore it together"]): cap(f't{i}.png',t)
