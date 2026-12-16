# Schneidet die FLUX-Bilder der Minispiele zu: Szenen, Texturen, Blaetter, Einzelteile.
# Aufruf im Projektordner: python tools/mini_bilder.py erde,fels,hund [x namen,fuer,kontaktbogen]
import sys, os
import numpy as np
from PIL import Image, ImageFilter
O='.runtime/flux/sdcpp/out/'; Z='assets/painted/mini/'
def szene(q,z,box=(44,24,1300,742)):
    Image.open(O+q+'_1.png').convert('RGB').crop(box).resize((1344,768),Image.LANCZOS).save(Z+z+'.png')
def textur(q,z,box,mal=1.0):
    im=Image.open(O+q+'_1.png').convert('RGB')
    a=np.asarray(im).astype(float)
    low=np.asarray(im.convert('L').filter(ImageFilter.GaussianBlur(90))).astype(float)[...,None]
    a=np.clip(a*(low.mean()/low)*mal*np.array([1.06,1.0,0.9]),0,255).astype('uint8')
    t=Image.fromarray(a).crop(box).resize((512,512),Image.LANCZOS)
    g=Image.new('RGB',(1024,1024)); m=Image.FLIP_LEFT_RIGHT; n=Image.FLIP_TOP_BOTTOM
    g.paste(t,(0,0)); g.paste(t.transpose(m),(512,0)); g.paste(t.transpose(n),(0,512)); g.paste(t.transpose(m).transpose(n),(512,512))
    g.save(Z+z+'.png')
def blatt(q,namen,spalten,zeilen):
    from scipy import ndimage
    im=Image.open(O+q+'_1.png').convert('RGB'); W,H=im.size
    for i,n in enumerate(namen):
        x,y=i%spalten,i//spalten; cw,ch=W/spalten,H/zeilen; u=0.04
        zelle=im.crop((int(max(0,(x-u)*cw)),int(max(0,(y-u)*ch)),int(min(W,(x+1+u)*cw)),int(min(H,(y+1+u)*ch))))
        # Grauer Grund: von aussen zugaenglich und nahe an der Grundfarbe.
        a=np.asarray(zelle).astype(float)
        rand=np.concatenate([a[:8].reshape(-1,3),a[-8:].reshape(-1,3),a[:,:8].reshape(-1,3),a[:,-8:].reshape(-1,3)]); grund=np.median(rand,0)
        abst=np.sqrt(((a-grund)**2).sum(2)); nah=(abst<70)&(a.mean(2)>110)
        lab,m=ndimage.label(nah); r=set(lab[0])|set(lab[-1])|set(lab[:,0])|set(lab[:,-1]); r.discard(0)
        for j in range(1,m+1):
            t=lab==j
            if i>=0 and j not in r and t.sum()>250 and abst[t].mean()<26 and a[t].std(0).max()<(16 if t.sum()>4000 else 9): r.add(j)
        fest=~np.isin(lab,list(r))
        lab,k=ndimage.label(fest); h,w=fest.shape
        gr=ndimage.sum(fest,lab,range(1,k+1)); mitte=ndimage.center_of_mass(fest,lab,range(1,k+1))
        gut=np.zeros_like(fest)
        for j in range(k):
            my,mx=mitte[j]
            if gr[j]>max(gr)*0.02 and 0.1*w<mx<0.9*w and 0.08*h<my<0.92*h: gut|=lab==j+1
        al=Image.fromarray((ndimage.binary_erosion(gut,iterations=1)*255).astype('uint8')).filter(ImageFilter.GaussianBlur(0.8))
        zelle.putalpha(al); zelle=zelle.crop(al.getbbox()); zelle.thumbnail((256,256),Image.LANCZOS); 'x' in n[-2:] and n.endswith('_x') or zelle.save(Z+n+'.png'); print(n,zelle.size)
A={
'backstube':lambda:szene('Szene_backstube','backstube'),
'schmiede':lambda:szene('Szene_schmiede','schmiede'),
'festplatz':lambda:szene('Szene_festplatz','festplatz',(10,0,1344,762)),
'wiese':lambda:szene('Szene_wiese','wiese'),
'bergwiese':lambda:Image.open(O+'Szene_bergwiese_1.png').convert('RGB').crop((56,326,1296,588)).save(Z+'bergwiese.png'),
'erde':lambda:textur('Textur_erde','erde',(200,150,840,790),0.72),
'fels':lambda:textur('Textur_fels','fels',(20,20,1004,1004),0.72),
'schatz':lambda:blatt('Blatt_schatz',['schatz_'+k for k in ['erz','kohle','gold','rubin','saphir','amethyst','lampe','oel','stuetze']],3,3),
'gebaeck':lambda:blatt('Blatt_gebaeck',['gebaeck_'+k for k in ['roggenbrot','x','beerentoertchen','kaesestange','honigbrot','x','kraeuterfladen','x','pflaumenkuchen']],3,3),
'teile':lambda:blatt('Blatt_schmiede',['schmiede_'+k for k in ['x','x','schluessel','gabel','glocke','laterne']],3,2),
'fest':lambda:blatt('Blatt_fest',['fest_'+k for k in ['saft','musik','x','laterne','tanz','feuer','bogen','bank','x']],3,3),
**{k:(lambda q,z:lambda:blatt('Ding_'+q,[z],1,1))(q,z) for k,q,z in [(q,q,z) for q,z in {'apfelkuchen':'gebaeck_apfelkuchen','hefezopf':'gebaeck_hefezopf','kuerbisbrot':'gebaeck_kuerbisbrot','axt':'schmiede_axt','brotstand':'fest_brot','ringwurf':'fest_spiel','stein':'stein'}.items()]},
'hund':lambda:blatt('Tier_hund',['hund'],1,1),
}
for k in sys.argv[1].split(','): A[k]()

def blick(namen,z):
    g=Image.new('RGB',(200*len(namen),200),(120,170,90))
    for i,n in enumerate(namen):
        im=Image.open(Z+n+'.png'); im.thumbnail((190,190)); g.paste(im,(i*200+5,5),im)
    g.save('build/qa/'+z+'.png')
if len(sys.argv)>3: blick(sys.argv[3].split(','),'blick')
