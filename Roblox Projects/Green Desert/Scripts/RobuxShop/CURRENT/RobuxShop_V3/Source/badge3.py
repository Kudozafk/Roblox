src=open('badge.py').read()
i=src.index("for k in('Camel'"); j=src.index("fonts=["); k=src.index("badge('Camel'")
exec(src[:i]+src[j:k])
import math
a=Image.open(O+'StaffPic.png').convert('RGBA'); x0,y0,x1,y1=a.getbbox(); a=a.crop((x0-20,y0-10,x1+20,y0+int((y1-y0)*.62))).rotate(-32,expand=True,resample=Image.BICUBIC); a.save('/tmp/st.png')
j=Image.open(O+'JetpackPic_0.png').convert('RGBA'); j=j.crop(j.getbbox()); j=j.resize((j.width*2,j.height*2),Image.LANCZOS); j.save('/tmp/jp.png')
purple=((226,180,255),(104,40,160))
badge('Water Jetpack',cut('/tmp/jp.png',11),*purple,scale=.80)
badge('Magic Water Staff',cut('/tmp/st.png',9),*blue,scale=.77)
# endless water: the pouring jar over a white infinity sign
badge('Auto Refill',F+'Rocket.png',*blue,scale=.60,dy=-90)
p='/mnt/user-data/outputs/pass_icons/Auto Refill.png'; im=Image.open(p).resize((1024,1024),Image.LANCZOS); d=ImageDraw.Draw(im)
P=[(512+230*math.cos(t)/(1+math.sin(t)**2)*1.0,800+250*math.sin(t)*math.cos(t)/(1+math.sin(t)**2)*1.15) for t in [i*2*math.pi/400 for i in range(401)]]
for r,c in((52,(44,24,8)),(28,(255,255,255))):
    for x,y in P: d.ellipse([x-r,y-r,x+r,y+r],fill=c)
im.resize((512,512),Image.LANCZOS).save(p)
n=['Auto Refill','Water Jetpack','Magic Water Staff']; W=Image.new('RGB',(3*400,400),(18,18,20))
for i,k in enumerate(n):
    a=Image.open(f'/mnt/user-data/outputs/pass_icons/{k}.png').resize((380,380)); m=Image.new('L',(380,380)); ImageDraw.Draw(m).ellipse([0,0,379,379],fill=255); W.paste(a,(10+i*400,10),m)
W.save('/mnt/user-data/outputs/New_Pass_Pictures.png')
