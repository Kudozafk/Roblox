import numpy as np,math
from scipy.ndimage import label,binary_dilation
h=np.load('h.npy'); q=math.sqrt(.5)
# voxel column centres sit half a cell from the samples
c4=(h[:-1,:-1]+h[1:,:-1]+h[:-1,1:]+h[1:,1:])/4; mn=np.minimum.reduce([h[:-1,:-1],h[1:,:-1],h[:-1,1:],h[1:,1:]])
X,Z=np.meshgrid(382+4*np.arange(171),342+4*np.arange(165)); S=(X-936)*q+(Z-836)*q; T=(X-936)*q-(Z-836)*q
def flood(mask,x,z): l,_=label(mask); return l==l[(z-342)//4,(x-382)//4]
L=10.6
lake=flood((c4<L)&((S<-117)|(S>60)),712,620)
prof_s=[-400,-119,-116,-112,-82,-60,-50,-30,-3]; prof=[24.4,24.4,24.4,24.6,25.6,27.4,28.4,29.4,29.4]
lev=np.interp(S,prof_s,prof)
ch=flood((c4<lev)&(S<=-3)&(S>=-117)&(np.abs(T)<56)&(c4>18)&((S>-100)|(np.abs(T+8)<29)),890,790)
up=flood((c4<101.3)&(S>3)&(c4>95.5)&((T<11)|(S>30)),964,868)
print('lake',lake.sum(),X[lake].min(),X[lake].max(),Z[lake].min(),Z[lake].max(),'channel',ch.sum(),S[ch].min(),T[ch].min(),T[ch].max(),'upper',up.sum(),X[up].min(),X[up].max(),Z[up].min(),Z[up].max(), 'lake depth',(L-c4[lake]).max(),'mean',(L-c4[lake]).mean())
code=np.full(c4.shape,'.'); 
def grow(m,allow): d=binary_dilation(m,np.ones((3,3)))&allow; return d
free=~(lake|ch|up)
gl=grow(lake,free&(S<-114)); gc=grow(ch,free&(S<=-1)&(S>=-117)&(c4>18)&((S>-100)|(np.abs(T+8)<30))); gu=grow(up,free&(S>3)&(c4>95.5)&(((T<12)&(T>-26))|(S>30)))
code[gl]='L'; code[gc]='C'; code[gu]='U'; code[lake]='L'; code[ch]='C'; code[up]='U'
x0,x1,z0,z1=540,1012,500,928
i0,i1=(x0-380)//4,(x1-380)//4; j0,j1=(z0-340)//4,(z1-340)//4
sub=code[j0:j1,i0:i1]; 
out=code.copy(); out[j0:j1,i0:i1]='.'; print('outside box',(out!='.').sum())
def rle(s):
    r='';k=0
    while k<len(s):
        n=k
        while n<len(s) and s[n]==s[k]: n+=1
        r+=f'{n-k}{s[k]}'; k=n
    return r
rows=[rle(''.join(r)) for r in sub]; txt='/'.join(rows); open('mask.txt','w').write(txt); print(len(txt),sub.shape)
for r in sub[::3]: print(''.join(r[::2]))
# volume against level, so the lake can rise at an even pace
for l in range(-4,12,1): print(l,int(np.clip(l-c4[lake],0,None).sum()*16),end='; ')
