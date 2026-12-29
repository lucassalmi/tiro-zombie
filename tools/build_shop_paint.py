"""Pinta as peças e as fotos da loja (roda uma vez; o resultado é versionado).

1) godot --path . -s res://tools/shop_icons.gd -- <pasta_das_fotos>   (precisa de janela)
2) python tools/build_shop_paint.py <pasta_das_fotos>
3) godot --headless --path . --import
"""
import glob, os, sys
import numpy as np
from PIL import Image, ImageFilter, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = sys.argv[1]
PIECES = os.path.join(ROOT, 'assets', 'ui', 'paint')
ICONS = os.path.join(ROOT, 'assets', 'ui', 'guns')
GEAR = ('molotov', 'mina', 'colete') # guardam as próprias cores; as armas são repintadas em metal e madeira
rng=np.random.default_rng(7)
def box(a,r):
    k=2*r+1
    p=np.pad(a,((r+1,r),(r+1,r))+((0,0),)*(a.ndim-2),'edge').cumsum(0).cumsum(1)
    return (p[k:,k:]-p[:-k,k:]-p[k:,:-k]+p[:-k,:-k])/k/k
def kuwahara(rgb,r):
    h=r//2; m=box(rgb,h); v=(box(rgb**2,h)-m**2).sum(2)
    best=None
    for dy in(-h,h):
        for dx in(-h,h):
            mm=np.roll(m,(dy,dx),(0,1)); vv=np.roll(v,(dy,dx),(0,1))
            if best is None: best,bv=mm.copy(),vv.copy()
            else:
                s=vv<bv; best[s]=mm[s]; bv[s]=vv[s]
    return best
def noise(h,w,sy,sx,oct=3):
    o=np.zeros((h,w)); a=1
    for i in range(oct):
        n=Image.fromarray(rng.random((max(2,int(h/sy)+2),max(2,int(w/sx)+2))).astype('f4')).resize((w,h),Image.BICUBIC)
        o+=a*(np.asarray(n)-.5); a*=.55; sy=max(1,sy/2.2); sx=max(1,sx/2.2)
    return o/np.abs(o).max()
def relief(hm,s):
    gy,gx=np.gradient(hm); return np.clip(1+s*(-gx-gy),.6,1.5)
def save(rgb,a,n): Image.fromarray(np.dstack([np.clip(rgb,0,1),np.clip(a,0,1)]).__mul__(255).astype('u1'),'RGBA').save(os.path.join(PIECES,n+'.png'))
def edge(h,w,m,amp):
    y,x=np.mgrid[:h,:w].astype(float)
    dx=np.minimum(x,w-1-x)+noise(h,w,26,26,4)*amp; dy=np.minimum(y,h-1-y)+noise(h,w,26,50,4)*amp
    return np.minimum(dx,dy)-m
sm=lambda x:np.clip(x+.5,0,1)
def camadas(h,w,cols,n,big,ang=None,soft=.9):
    """pinceladas largas umas sobre as outras; devolve cor e altura da tinta"""
    im=Image.new('RGB',(w,h),tuple(int(c*255) for c in cols[0])); hm=Image.new('L',(w,h),128)
    for k in range(n):
        L=int(big*(1.2+rng.random()*2.2)); B=int(big*(.35+rng.random()*.4)); c=cols[rng.integers(len(cols))]*(1+rng.normal()*.03)
        br=noise(B,L,3.2,L*.7,2); y,x=np.mgrid[:B,:L].astype(float); e=np.minimum(np.minimum(x,L-1-x)/(L*.16),np.minimum(y,B-1-y)/(B*.22))
        a=np.clip(e+br*.9,0,1)*soft
        tile=Image.fromarray((np.dstack([np.clip(c*(1+.05*br[...,None]),0,1),a])*255).astype('u1'),'RGBA')
        ht=Image.fromarray(np.clip(128+br*70+np.clip(.5-e,0,.5)*60,0,255).astype('u1')); al=tile.getchannel('A')
        t=(rng.random()*360 if ang is None else ang+rng.normal()*7); tile=tile.rotate(t,expand=True,resample=Image.BICUBIC); al=tile.getchannel('A'); ht=ht.rotate(t,expand=True,resample=Image.BICUBIC)
        q=(int(rng.random()*w-tile.width/2),int(rng.random()*h-tile.height/2)); im.paste(tile.convert('RGB'),q,al); hm.paste(ht,q,al)
    return np.asarray(im)/255.,np.asarray(hm.filter(ImageFilter.GaussianBlur(.9)))/255.
hexc=lambda s:np.array([int(s[i:i+2],16)/255 for i in(0,2,4)])
def stroke(n,col,w=640,h=128,amp=9,dry=.55):
    d=edge(h,w,12,amp); b=noise(h,w,7,420,2)+.45*noise(h,w,2.6,300,1); b/=np.abs(b).max(); y,x=np.mgrid[:h,:w].astype(float)
    ends=np.clip(1-np.minimum(x+6*noise(h,w,9,50,2),w-1-x)/58,0,1); c=hexc(col)
    a=sm(d*.8)*sm((b+dry*1.7-ends*1.05)*6)
    rgb,hm=camadas(h,w,[c,c*.94,np.clip(c*1.07,0,1)],26,max(20,h*.55),0,.7)
    save(rgb*(1+.07*b)[...,None]*relief(hm*9+b*1.6,.10)[...,None],a,n)
def frame(n,border,fill,bw,h=320,w=320,m=9,amp=4,fa=.93):
    d=edge(h,w,m,amp); a=sm(d*.8); st=noise(h,w,40,5,3)
    inner=sm((d-bw+noise(h,w,14,14,3)*bw*.9)*.7)
    dark=hexc(fill)*(1+.22*st)[...,None]; bc=hexc(border)*(1+.2*noise(h,w,6,6,3))[...,None]
    rgb=dark*inner[...,None]+bc*(1-inner[...,None])
    save(rgb,a*(inner*fa+(1-inner)*sm(noise(h,w,7,7,2)*3+1.6)),n)
def canvas(n,col,w=720,h=400,drip=True):
    ph=h-70 if drip else h; d=edge(ph,w,6,5); a=np.zeros((h,w)); a[:ph]=sm(d*.8); c=hexc(col)
    rgb,hm=camadas(h,w,[c,c*.97,c*np.array([.93,.93,.95]),np.clip(c*1.05,0,1)],170,54)
    rgb=rgb*relief(hm*9,.085)[...,None]
    if drip:
        im=Image.new('L',(w,h),0); dr=ImageDraw.Draw(im)
        for x,l,r in[(int(w*.86),52,4),(int(w*.885),26,3),(int(w*.12),18,3)]:
            dr.polygon([(x-r*3,ph-12),(x+r*3,ph-12),(x+r,ph+4),(x-r,ph+4)],fill=255); dr.rectangle([x-r,ph-14,x+r,ph+l-r],fill=255); dr.ellipse([x-r-1,ph+l-2*r-3,x+r+1,ph+l],fill=255)
        q=np.asarray(im.filter(ImageFilter.GaussianBlur(1)))/255.; a=np.maximum(a,q); rgb[ph-6:]=c*.96
    save(rgb,a,n)
def splat(n,w=300,h=220):
    im=Image.new('L',(w,h),0); dr=ImageDraw.Draw(im)
    for i in range(46):
        t=rng.random()*6.28; q=abs(rng.normal())*48; r=max(1.2,15*np.exp(-q/16)+rng.random()*3)
        x,y=w/2+np.cos(t)*q*1.4,h/2+np.sin(t)*q; dr.ellipse([x-r,y-r,x+r,y+r],fill=255)
        if q>40: dr.polygon([(x-r*.6,y),(x+r*.6,y),(x+np.cos(t)*r*4,y+np.sin(t)*r*4)],fill=255)
    save(np.full((h,w,3),.06),np.asarray(im.filter(ImageFilter.GaussianBlur(.8)))/255.*.9,n)
stroke('amarelo','E8B923'); stroke('titulo','EBBB22',900,170,13,.6); stroke('cinza','4A4B46'); stroke('barra','EFE9DC',480,40,3,.75); stroke('trilho','3A3C36',480,40,3,.8); stroke('vermelho','D9392F',240,90,5,.8)
frame('quadro','77776E','11130E',3,320,320,5,2.2); frame('quadro_amarelo','E8B923','11130E',4.5,320,320,5,2.2)
for n,c in(('creme','EFE9DC'),('verde','B9C76A')):
    frame('contorno_'+n,c,'11130E',5,110,340,6,2.6,.25); frame('contorno_p_'+n,c,'11130E',5,110,250,6,2.6,.25)
canvas('tela_cinza','77776F'); canvas('tela','E6DEC9'); canvas('tela_pequena','E6DEC9',240,240,False); splat('respingo')

def paint_photo(path):
    name = os.path.basename(path)[:-4]
    gear = name in GEAR
    im = Image.open(path).convert('RGBA'); bb = im.getchannel('A').getbbox()
    box_ = (bb[0]-24, bb[1]-24, bb[2]+24, bb[3]+24)
    im = im.crop(box_)
    x = np.asarray(im)/255.; a = x[..., 3:]; rgb = x[..., :3]
    g = Image.fromarray((a[..., 0]*255).astype('u1')); wide = g.filter(ImageFilter.MaxFilter(9))
    p = rgb*a + (1-a)*.05
    h, w = p.shape[:2]
    lines = os.path.join(RAW, 'lines_' + name + '.png')
    source = Image.open(lines) if os.path.exists(lines) else Image.open(path)
    nm = np.asarray(source.convert('RGB').crop(box_))/255.*a
    L = p.mean(2)
    t = noise(h, w, 16, 90, 3)
    if gear:
        warm = np.ones((h, w, 1))*.5
        p = np.clip(p*np.clip(1.15+.3*t, .7, 1.5)[..., None], 0, 1)
    else:
        warm = np.clip((p[..., 0]-p[..., 2])*4, 0, 1)[..., None]
        ny = nm[..., 1]*2-1
        shade = np.clip(.85+.55*ny+.28*t, .35, 1.9)[..., None]
        metal = np.array([.155,.165,.18])*shade*(1+np.array([-.10,0,.14])*noise(h,w,40,60,2)[...,None])*(.45+L[...,None]*2.6)
        wood = np.array([.50,.235,.10])*shade*(1+.28*noise(h,w,5,130,3)[...,None])*(.55+L[...,None]*1.25)
        p = np.clip(metal*(1-warm)+wood*warm, 0, 1)
    r1, r2 = (6, 4) if gear else (10, 6)
    p = kuwahara(kuwahara(p, r1), r2)
    e = np.zeros((h, w))
    for k in range(3):
        c = np.asarray(Image.fromarray((nm[...,k]*255).astype('u1')).filter(ImageFilter.GaussianBlur(1.3)))/255.
        gy, gx = np.gradient(c); e = np.maximum(e, np.hypot(gx, gy))
    ink = np.clip(e*20-.35, 0, 1)*np.clip(1+noise(h,w,12,30,2)*.6, .3, 1)
    lit = np.clip(np.roll(ink,4,0)-ink, 0, 1)*np.clip(.6+noise(h,w,8,40,2), 0, 1)
    p = p*(1-.85*ink)[...,None] + lit[...,None]*(np.array([.30,.33,.36])*(1-warm)+np.array([.38,.24,.12])*warm)
    al = np.asarray(wide.filter(ImageFilter.GaussianBlur(1.6)))/255.
    inside = np.asarray(g.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(1)))/255.
    p = p*inside[...,None] + np.array([.05,.05,.045])*(1-inside[...,None])
    o = Image.fromarray((np.dstack([np.clip(p,0,1), al])*255).astype('u1'), 'RGBA')
    o.thumbnail((400, 400) if gear else (900, 500), Image.LANCZOS)
    o.save(os.path.join(ICONS, name + '.png'))

for f in sorted(glob.glob(os.path.join(RAW, '*.png'))):
    if not os.path.basename(f).startswith('lines_'):
        paint_photo(f)

# imagens de tela: sem compressão de placa e com mipmaps
for f in glob.glob(os.path.join(PIECES, '*.png.import')) + glob.glob(os.path.join(ICONS, '*.png.import')):
    s = open(f, encoding='utf-8').read().replace('mipmaps/generate=false', 'mipmaps/generate=true').replace('compress/mode=2', 'compress/mode=0')
    open(f, 'w', encoding='utf-8', newline='\n').write(s)
print('pintado')
