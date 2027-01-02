import numpy as np,subprocess,sys,cv2
from PIL import Image
W,H,FPS,B=1920,1080,30,0.625
SEG=[(0,'s14',1.0,{}),(4,'s1',3.05,{}),(6.5,'s1',7.36,{}),(10,'s2',6.3,{}),(12,'s2',13.85,{}),(14,'s2',18.0,{}),(16,'s4',4.12,{}),(18,'s18',3.9,{}),(22,'s19',2.53,{}),(24,'s20',8.1,{}),(26,'s20',4.7,{}),
(28,'s3',1.0,{'z':1.25}),(29.5,'s3',2.65,{'z':1.25}),(31.5,'s3',18.35,{'z':1.25}),(34,'s5',1.9,{}),(36,'s5',4.75,{}),(38,'s11',4.25,{}),(40,'s15',5.32,{}),(42,'s6',2.4,{}),(44,'s6',7.8,{}),(46,'s8',2.2,{}),(50,'s16',0.45,{}),
(56,'s9',5.75,{}),(59,'s16',7.3,{}),(61,'s13',4.0,{}),(63,'s13',11.0,{}),(66,'s21',4.2,{}),(69,'s22',1.6,{}),(72,'s22',9.0,{'end':1})]
END=49.9; N=int(END*FPS)
CAPS=[('t0.png',4.8,9.6),('t2.png',28.5,33.6),('t4.png',40.6,49.4),('t5.png',66.3,71.6)]
FL={8:.55,40:.6,56:.7,72:.9,29.5:.3,31.5:.35,50:.3}
b=np.asarray(Image.open('lB.jpg').convert('RGB')).astype(np.float32)/255; w=np.asarray(Image.open('lW.jpg').convert('RGB')).astype(np.float32)/255
A=np.clip(1-(w-b).mean(2),0,1); A[A<.03]=0; LC=np.where(A[...,None]>0.02,b/np.maximum(A[...,None],.02),0); LC=np.clip(LC,0,1); LP=np.dstack([LC*A[...,None],A]) # premultiplied
LP=LP[185:740,390:1590]
def prem(p): a=np.asarray(Image.open(p)).astype(np.float32)/255; return np.dstack([a[...,:3]*a[...,3:],a[...,3]])
CP=[(prem(p),s*B,e*B) for p,s,e in CAPS]
yy,xx=np.mgrid[0:H,0:W].astype(np.float32); VG=(1-.20*np.clip((((xx-W/2)/(W/2))**2+((yy-H/2)/(H/2))**2)/2,0,1)**1.3)[...,None]
LUT=np.arange(256)/255.; LUT=np.clip(LUT+ .05*np.sin((LUT-.5)*2*np.pi)*(1) ,0,1).astype(np.float32) # a light S curve
def ease(x): x=min(max(x,0),1); return 1-(1-x)**3
def back(x): x=min(max(x,0),1); c=1.70158; return 1+(c+1)*(x-1)**3+c*(x-1)**2
def over(img,lay,a,x=0,y=0): 
    h,wd=lay.shape[:2]; r=img[y:y+h,x:x+wd]; r[:]=r*(1-lay[...,3:]*a)+lay[...,:3]*a
def seg_at(f):
    t=f/FPS; i=max(k for k,s in enumerate(SEG) if s[0]*B<=t+1e-6); return i
def fx(img,f):
    t=f/FPS; i=seg_at(f); s=SEG[i]; lt=t-s[0]*B; 
    z=s[3].get('z',1)*(1+.05*(1-ease(lt/.28))*(0 if i==0 else 1)); 
    if z>1.001:
        M=np.float32([[z,0,W/2*(1-z)],[0,z,H/2*(1-z)]]); img=cv2.warpAffine(img,M,(W,H),flags=cv2.INTER_LINEAR)
    x=LUT[img]*VG
    for bt,g in FL.items():
        d=t-bt*B
        if 0<=d<.4: x=x+(1-x)*g*(1-d/.4)**2
    for lay,a,e in CP:
        if a<=t<=e:
            k=min(ease((t-a)/.25),ease((e-t)/.2)); dy=int((1-ease((t-a)/.3))*26); l=lay[860-26:1040]; 
            over(x,l,k,0,860-26+dy) if 860-26+dy+l.shape[0]<=H else over(x,l[:H-(860-26+dy)],k,0,860-26+dy)
    if s[3].get('end'):
        q=back((lt-.05)/.5)
        if lt>.05:
            sc=(.72+.28*q)*(1+.012*lt)*1.08; L=cv2.resize(LP,None,fx=sc,fy=sc,interpolation=cv2.INTER_LINEAR if sc>1 else cv2.INTER_AREA); h,wd=L.shape[:2]; x=x*(1-.16*ease(lt/.5)); over(x,L,ease((lt-.05)/.15),(W-wd)//2,(H-h)//2-20)
    if t<.9: x=x*ease(t/.9)
    if t>END-.9: x=x*max(0,(END-t)/.9)
    return (np.clip(x,0,1)*255+.5).astype(np.uint8)
VF='scale=1936:1081:flags=lanczos,crop=1920:1080,unsharp=5:5:0.35'
def frame(f):
    i=seg_at(f); s=SEG[i]; t=s[2]+f/FPS-s[0]*B; r=subprocess.run(['ffmpeg','-v','error','-ss',f'{t:.3f}','-i',f'clips/{s[1]}.mp4','-frames:v','1','-vf',VF,'-f','rawvideo','-pix_fmt','rgb24','-'],capture_output=True).stdout
    return fx(np.frombuffer(r,np.uint8).reshape(H,W,3).copy(),f)
if __name__=='__main__':
    if sys.argv[1]=='sheet': # two frames of every shot
        ims=[]
        for i,s in enumerate(SEG):
            e=(SEG[i+1][0]*B if i+1<len(SEG) else END)
            for k in(.12,.88): f=int((s[0]*B+(e-s[0]*B)*k)*FPS); ims.append(cv2.resize(frame(f),(384,216),interpolation=cv2.INTER_AREA))
        while len(ims)%10: ims.append(np.zeros((216,384,3),np.uint8))
        rows=[np.hstack(ims[i:i+5]) for i in range(0,len(ims),5)]; Image.fromarray(np.vstack(rows)).save('sheet.png')
    elif sys.argv[1]=='one': Image.fromarray(frame(int(float(sys.argv[2])*FPS))).save('one.png')
    else:
        out=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s','1920x1080','-r','30','-i','-','-i','mix.wav','-c:v','libx264','-preset','medium','-crf','17','-maxrate','22M','-bufsize','30M','-pix_fmt','yuv420p','-color_primaries','bt709','-color_trc','bt709','-colorspace','bt709','-c:a','aac','-b:a','256k','-movflags','+faststart','-t',str(END),'tmp_trailer.mp4'],stdin=subprocess.PIPE)
        for i,s in enumerate(SEG):
            f0=int(round(s[0]*B*FPS)); f1=int(round((SEG[i+1][0]*B if i+1<len(SEG) else END)*FPS)); n=f1-f0
            p=subprocess.Popen(['ffmpeg','-v','error','-ss',f'{s[2]:.3f}','-i',f'clips/{s[1]}.mp4','-vf','fps=30,'+VF,'-frames:v',str(n+1),'-f','rawvideo','-pix_fmt','rgb24','-'],stdout=subprocess.PIPE); last=None
            for k in range(n):
                r=p.stdout.read(W*H*3); last=np.frombuffer(r,np.uint8).reshape(H,W,3).copy() if len(r)==W*H*3 else last
                out.stdin.write(fx(last.copy(),f0+k).tobytes())
            p.kill()
        out.stdin.close(); print(out.wait())
