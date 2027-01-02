import json,random,math
rr=random.Random(77); L=[]; G=[0]
def ht(r,a):  # sand height (studs over the floor) outside the colonnade; same formula is written into the terrain
    if r<167: return -.8
    x,z=r*math.sin(math.radians(a)),-r*math.cos(math.radians(a))
    h=2.2+2.6*math.sin(x*.043+1.1)*math.sin(z*.051+.4)+1.6*math.sin(x*.021-z*.034+2)
    h*=min(1,max(0,(r-167)/9)); s=max(0,1-abs(a%360-180)/34.)          # higher behind the entrance terrace
    h+=6.0*min(1,s*3)*(1 if r<176 else max(0,1-(r-176)/22)); h-=max(0,(r-196)/12)**2*6
    return h
def A(item,r,a,y=0,face=None,s=1,yaw=None):
    x,z=r*math.sin(math.radians(a)),-r*math.cos(math.radians(a)); L.append(dict(i=item,g=G[0],x=round(x,2),y=round(y,2),z=round(z,2),yaw=round(-a if yaw is None else yaw,1),s=round(s,3)))
for it in('Floor','Fountain','Terrace','Beds','Pool','Island'): L.append(dict(i=it,x=0,y=0,z=0,yaw=0,s=1))
for n,a in enumerate((-48,-24,0,24,48)): A('Gate',118,a)
for a in(72,90,108): A('Board',130,a)
for a in(60,122,238,300): A('Canopy',78,a); A('Lounge',78,a,yaw=-a+90+25); A('Agave',78,a,2.5,s=.8,yaw=30)
for k in range(40):
    a=k*9
    if a in(261,270,279): continue
    A('Bay',160,a); 
    if k%2==0: A('Lattice',160,a)
    else: A('HangLantern',160,a,29.6)
    if k in(3,8,12,17,23,28,32,37): A('Bougain',160,a)
beds=[(57,66),(114,147),(213,246),(294,303)]
for a,b in beds:
    ps=[(a+b)/2] if b-a<20 else [a+4.5,(a+b)/2,b-4.5]
    for j,p in enumerate(ps): A('PalmA' if j%2==0 else 'PalmB',146+rr.uniform(-1,1),p,3.2,yaw=rr.uniform(0,360),s=rr.uniform(.92,1.08))
    q=a+1.6
    while q<b-1:
        if min(abs(q-p) for p in ps)>1.0:
            A(rr.choice(['Agave','Aloe','Barrel','Grass','GrassGreen','Flowers','Flowers','Aloe']),rr.choice((142,144,148,150.5)),q,3.3,yaw=rr.uniform(0,360),s=rr.uniform(.75,1.1))
        q+=1.15
for a in(123.5,137.5,222.5,236.5): A('FireBowl',124,a); A('Table',127.5,a+4.6); A('Table',127.5,a-4.6)
L.append(dict(i='Daybed',x=-159,y=3.55,z=0,yaw=0,s=1)); 
for z in(41,-41):
    L.append(dict(i='Daybed',x=-128,y=0,z=z,yaw=0 if z>0 else 180,s=1)); L.append(dict(i='Table',x=-119,y=0,z=z,yaw=0,s=.8)); L.append(dict(i='FloorLantern',x=-136,y=0,z=z+(4 if z>0 else -4),yaw=0,s=1))
for a in(151.6,208.4): A('FloorLantern',120,a,10.6 if False else 0,s=1.1)
for a in(-60,-36,-12,12,36,60): A('FloorLantern',112,a,s=1.2)
for a in(-36,-12,12,36): A('Agave',122,a,0,s=.01) if False else None
# the dunes
sp=[]
def free(x,z,d): return all((x-u)**2+(z-v)**2>d*d for u,v in sp)
def dune(item,n,d,r0,r1,s0,s1,sink=.3):
    c=t=0
    while c<n and t<4000:
        t+=1; r,a=rr.uniform(r0,r1),rr.uniform(0,360); x,z=r*math.sin(math.radians(a)),-r*math.cos(math.radians(a))
        if x<-100 and abs(z)<42: continue
        if not free(x,z,d): continue
        sp.append((x,z)); A(item,r,a,ht(r,a)-sink,yaw=rr.uniform(0,360),s=rr.uniform(s0,s1)); c+=1
G[0]=1
dune('PalmA',11,20,171,192,.95,1.3,.6); dune('PalmB',9,18,171,194,.95,1.25,.6); dune('Saguaro',10,15,172,196,.85,1.25); dune('Rock1',9,12,172,199,.8,1.5,1.5); dune('Rock2',12,9,171,200,.7,1.4,.9)
dune('Barrel',12,7,170,198,.8,1.3); dune('Agave',14,7,170,198,.8,1.3); dune('Grass',26,6,169,200,.9,1.4); dune('Flowers',16,6,169,198,.9,1.4); dune('Aloe',10,6,169,198,.9,1.3)
G[0]=0
isl=[(330,20,-34,1.5),(390,63,30,1.9),(345,118,-60,1.2),(420,200,24,1.6),(350,247,-40,1.1),(470,318,46,2.3),(520,95,70,1.7)]
for r,a,y,s in isl:
    A('Islet',r,a,y,yaw=a*3,s=s)
    for k in range(3):
        q=rr.uniform(0,6.28); d=rr.uniform(4,13)*s; x,z=r*math.sin(math.radians(a))+math.cos(q)*d,-r*math.cos(math.radians(a))+math.sin(q)*d; rad=math.hypot(x-r*math.sin(math.radians(a)),z+r*math.cos(math.radians(a)))/s
        L.append(dict(i=['PalmA','PalmB','Saguaro'][k%3],x=round(x,1),y=round(y+(2.4-1.5*(rad/18)**2)*s-.4,1),z=round(z,1),yaw=round(rr.uniform(0,360)),s=round(1.1+.25*s,2)))
for i in range(16): a=i*22.5+rr.uniform(-8,8); A('Cloud',rr.uniform(250,430),a,-rr.uniform(75,135),yaw=rr.uniform(0,360),s=rr.uniform(2.2,3.6))
for i in range(9): A('Cloud',rr.uniform(560,800),i*40+rr.uniform(-12,12),rr.uniform(-60,60),yaw=rr.uniform(0,360),s=rr.uniform(2.6,4.4))
json.dump(L,open('/home/claude/sky/layout.json','w'),separators=(',',':')); from collections import Counter; print(Counter(d['i'] for d in L),len(L))
