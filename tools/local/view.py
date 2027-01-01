import os
"""view.py out.json вид кадры(через запятую или a:b:шаг) лист.jpg [cols] [ширина] [масштаб]. Виды: side left front back top 34 feet film phone"""
import sys,json,numpy as np
sys.path.insert(0,'tools/local'); import pv
from PIL import Image,ImageDraw
S0={}
from PIL import ImageFont
import glob
FONT=ImageFont.truetype((glob.glob('/usr/share/fonts/**/DejaVuSans.ttf',recursive=True)+glob.glob('/usr/share/fonts/**/*.ttf',recursive=True))[0],10)
KIT={} # лепные вещи трюков: сетка в долях размера и цвета граней (out/local/kit_*.json это skin.json набора от export.py)
for path in glob.glob('out/local/kit_*.json'):
    look=json.load(open('assets/models/'+path.split('/')[-1]))['slots']; PK=np.array([[int(h[i:i+2],16) for i in(1,3,5)] for h in look.values()],float)
    for name,m in json.load(open(path)).items():
        m=next(iter(m.values())); P=np.array(m['p']).reshape(-1,3); lo,hi=P.min(0),P.max(0); c=np.array(m['c'])[::3].astype(int); KIT[name]=((P-(lo+hi)/2)/(hi-lo),np.concatenate([PK[c],np.zeros((len(c),1))],1))
def cf(a): a=np.array(a); return a[3:].reshape(3,3),a[:3]
def main(src,view,sel,out,cols=6,w=330,zoom=1.0,mark=None):
    D=json.load(open(src)); F=D['frames']; k=D['kind']; S0['s']=next((f['s'] for f in F if f.get('s')),1); bones,names,par,ms,pal=pv.load(k)
    if ':' in sel: a,b,c=(sel.split(':')+['1'])[:3]; sel=list(range(int(a or 0),min(int(b or len(F)),len(F)),int(c)))
    else: sel=[int(x) for x in sel.split(',')]
    S0['s']=next((f['s'] for f in F if f.get('s')),1)
    idx=[]
    for key,P,c,b,wt in ms:
        wt=wt/wt.sum(1)[:,None]; idx.append([(nm,np.where(b==i,wt,0).sum(1)) for i,nm in enumerate(names)])
    cc=[]
    plist=list(pal) if isinstance(pal,list) else list(pal.values())
    def hexc(h): h=h if isinstance(h,str) else h[0]; h=h.lstrip('#'); return [int(h[i:i+2],16) for i in(0,2,4)]
    PAL=np.array([hexc(h) for h in plist],float)
    ims=[]
    for n in sel:
        f=F[n]; polys=[]; cols_=[]
        if 'rig' in f:
            s=f.get('s') or S0.get('s') or next(x['s'] for x in F if x.get('s')); S0['s']=s
            for (key,P,c,b,wt),wl in zip(ms,idx):
                q=np.zeros_like(P)
                for nm,ww in wl:
                    m=ww>0
                    if m.any(): R,t=cf(f['rig'][nm]); q[m]+=ww[m,None]*(((P[m]-np.array(bones[nm]))*s)@R.T+t)
                T=q.reshape(-1,3,3); ci=np.array(c).reshape(-1)[::3] if len(c)==len(q) else np.array(c).reshape(-1)
                polys.append(T); cols_.append(np.concatenate([PAL[ci.astype(int)],np.full((len(T),1),(1.-(f.get('core') or 0) if key in ('GlowCore','GlowVein') else 1.) if key.startswith('Glow') else 0)],1))
        nr=sum(len(t) for t in polys); al=f.get('veil') or 0 # просвечивает: слои складываются, изнанка не видна, как в игре
        def box(a,size,col,shape=''):
            R,t=cf(a); v=pv.box(t,size,R,col,shape=='Wedge')
            for quad,_ in v: polys.append(np.array([[quad[0],quad[1],quad[2]],[quad[0],quad[2],quad[3]]])); cols_.append(np.array([[*col,0]]*2,float))
        man={'Head':(245,205,60),'LeftHand':(245,205,60),'RightHand':(200,150,20),'LeftFoot':(40,40,50),'RightFoot':(90,40,40),'Left Leg':(40,120,40),'Right Leg':(90,160,60)}
        for nm,(a,size) in f['man'].items(): box(a,size,man.get(nm,(30,90,200) if 'Torso' in nm else ((230,180,40) if 'Arm' in nm else ((60,60,80) if 'Left' in nm else (110,60,60)))))
        for a,size,col,tr,sh in f['props']: 
            if sh in KIT: # вещь лепного набора: настоящая сетка
                P,c=KIT[sh]; R,t=cf(a); polys.append(((P*np.array(size))@R.T+t).reshape(-1,3,3)); cols_.append(c)
            elif max(size)<30: box(a,size,tuple(255*np.array(col)),sh)
        T=np.concatenate(polys); C=np.concatenate(cols_)
        if view!='feet' and not os.environ.get('KEEPLOW'): # что под снегом, того не видно; KEEPLOW=1 показать
            up=T[...,1].mean(1)>0; nr=int(up[:nr].sum()); T=T[up]; C=C[up]
        at=f.get('at') or S0.get('at') or f['man']['Head'][0]; S0['at']=at; R0,t0=cf(at); yaw=np.arctan2(-R0[0,2]*-1,R0[2,2]); Y=np.array([[np.cos(yaw),0,np.sin(yaw)],[0,1,0],[-np.sin(yaw),0,np.cos(yaw)]])
        H=16/zoom
        if view in('film','phone'):
            Rc,tc=cf(f['cam']); fov=70; asp=844/390 if view=='phone' else 16/9
        else:
            d={'side':(1,0.12,0),'left':(-1,0.12,0),'front':(0,.1,-1),'back':(0,.1,1),'top':(0,1,.01),'34':(-1,.5,-1),'43':(1,.5,1),'34b':(-1,.45,1),'34r':(1,.45,1),'feet':(-.8,.22,-1)}[view]; d=np.array(d,float); d/=np.linalg.norm(d)
            t1=np.array([t0[0],float(__import__('os').environ.get('FOLLOW',0))*max(0,f['man']['Head'][0][1]-9),t0[2]])
            if view=='feet': # сход: игрок в середине кадра, его ступни и снег под ними видны целиком
                tor=f['man'].get('UpperTorso') or f['man']['Torso']; t1=(t1+np.array([tor[0][0],0,tor[0][2]]))/2-np.array([0,H*.05,0])
            mid=t1+np.array([0,H*.42,0]); z=Y@d
            if __import__('os').environ.get('RIDER'): mid=np.array((f['man'].get('LowerTorso') or f['man']['Torso'])[0][:3]) # RIDER=1: седок в середине кадра, видно, как лежат ноги
            x=np.cross((0,1,0),z); x/=np.linalg.norm(x); y=np.cross(z,x); Rc=np.stack([x,y,z],1); fov=22; tc=mid+z*(H/2/np.tan(np.radians(fov/2))); asp=1
        h=int(w/asp); im=Image.new('RGB',(w,h),(196,216,238)); dr=ImageDraw.Draw(im)
        fl=h/2/np.tan(np.radians(fov/2))
        def proj(P): q=(P-tc)@Rc; z=np.minimum(-.3,q[...,2]); return np.stack([w/2-q[...,0]/z*fl,h/2+q[...,1]/z*fl],-1),q[...,2]
        # снег: сетка линий
        g=np.array([t0[0],0,t0[2]]); gx=np.round(g/4)*4
        q,z=proj(np.array([gx+np.array([a*200,0,b*200])+np.array([0,0,0]) for a,b in((-1,-1),(1,-1),(1,1),(-1,1))]))
        up=Rc[1]; hz=h/2+ (-(Rc[:,2]@np.array([0,1,0]))*0)
        # горизонт
        fwd=-Rc[:,2]; pitch=np.arcsin(fwd[1]); yh=h/2+np.tan(pitch)*fl; dr.rectangle([0,max(0,yh),w,h],fill=(238,244,251))
        for i in range(-12,13):
            for a,b in((gx+[i*4,0,-48],gx+[i*4,0,48]),(gx+[-48,0,i*4],gx+[48,0,i*4])):
                pts=np.linspace(a,b,13); q,z=proj(pts)
                for j in range(12):
                    if z[j]<-.5 and z[j+1]<-.5: dr.line([tuple(q[j]),tuple(q[j+1])],fill=(214,226,240))
        nn=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); ln=np.linalg.norm(nn,axis=1)+1e-9; sh=np.abs(nn@np.array([.35,.85,.3]))/ln
        # тень
        S=T.copy(); S[...,1]=0.02; q,z=proj(S)
        for t,zz in zip(q[::2],z[::2]):
            if zz.max()<-.5: dr.polygon([tuple(p) for p in t],fill=(206,219,236))
        q,z=proj(T); o=np.argsort(z.mean(1)); dv=ImageDraw.Draw(im,'RGBA') if al or f.get('core') else None; face=((nn*(T.mean(1)-tc)).sum(1)<0)
        col=np.where(C[:,3:]>0,C[:,:3]*1.05,C[:,:3]*(.55+.5*sh[:,None])).clip(0,255).astype(int)
        for i in o:
            if al and i<nr:
                if z[i].max()<-.5 and face[i]: dv.polygon([tuple(p) for p in q[i]],fill=(*col[i],int(255*(1-al))))
            elif 0<C[i,3]<1:
                if z[i].max()<-.5: dv.polygon([tuple(p) for p in q[i]],fill=(*col[i],int(255*C[i,3])))
            elif z[i].max()<-.5: dr.polygon([tuple(p) for p in q[i]],fill=tuple(col[i]))
        for b in f['b'] if isinstance(f['b'],list) else []:
            q,z=proj(np.array([b[:3]]))
            if z[0]<-.5: r=max(2,b[4]*fl/-z[0]*.5*min(3,b[3]**.4)); dr.ellipse([q[0][0]-r,q[0][1]-r,q[0][0]+r,q[0][1]+r],outline=tuple(int(255*x*.9) for x in b[6]))
        for n_ in (mark or '').split(','):
            if n_ and 'rig' in f: q,z=proj(np.array([f['rig'][n_][:3]])); x,y=q[0]; dr.ellipse([x-3,y-3,x+3,y+3],fill=(255,0,200)); dr.text((x+4,y-5),n_,fill=(0,0,0))
        dr.rectangle([0,0,w,11],fill=(0,0,0)); dr.text((2,0),f"{n} {f['t']:.2f} {f['mark']} {f.get('state','')}"+("   КРЫЛО ВНИЗ, ТЕЛО ВВЕРХ" if str(n) in os.environ.get('DOWN','').split(',') else ''),fill=(255,255,255),font=FONT); ims.append(im)
    wd,hd=ims[0].size; S=Image.new('RGB',(wd*cols,hd*((len(ims)+cols-1)//cols)))
    for i,im in enumerate(ims): S.paste(im,(wd*(i%cols),hd*(i//cols)))
    S.save(out,quality=88); print(out,S.size)
if __name__=='__main__':
    a=sys.argv; main(a[1],a[2],a[3],a[4],int(a[5]) if len(a)>5 else 6,int(a[6]) if len(a)>6 else 330,float(a[7]) if len(a)>7 else 1.0,a[8] if len(a)>8 else None)
