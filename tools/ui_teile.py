# Schneidet die FLUX-Bilder der Oberflaeche (Moos und Holz) zu.
# Aufruf im Projektordner: python tools/ui_teile.py [name,name...]
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage
O='.runtime/flux/sdcpp/out/'; Z='assets/painted/ui/'
def frei(q,innen=False):
    """Grauen Grund entfernen, der von aussen erreichbar ist."""
    im=Image.open(O+q+'.png').convert('RGB'); a=np.asarray(im).astype(float)
    grund=np.asarray(im.filter(ImageFilter.GaussianBlur(1)))[:12].reshape(-1,3).mean(0)
    sat=a.max(2)-a.min(2)
    nah=(np.sqrt(((a-grund)**2).sum(2))<62)&(sat<34)&(a.mean(2)>118)
    lab,n=ndimage.label(nah); r=set(lab[0])|set(lab[-1])|set(lab[:,0])|set(lab[:,-1]); r.discard(0)
    fest=~np.isin(lab,list(r)); lab,n=ndimage.label(fest)
    gr=ndimage.sum(fest,lab,range(1,n+1)); fest=lab==int(np.argmax(gr))+1
    al=Image.fromarray((ndimage.binary_erosion(fest,iterations=1)*255).astype('uint8')).filter(ImageFilter.GaussianBlur(0.8))
    im.putalpha(al); return im.crop(al.getbbox())
def speichern(im,z,breite):
    im=im.resize((breite,round(im.height*breite/im.width)),Image.LANCZOS); im.save(Z+z+'.png'); print(z,im.size)
def ruhig(im):
    """Maserung in der Mitte daempfen: dort steht die Beschriftung."""
    glatt=im.convert('RGB').filter(ImageFilter.GaussianBlur(22)); m=Image.new('L',im.size,0)
    r=round(im.height*0.12); m.paste(165,(r,r,im.width-r,im.height-r)); m=m.filter(ImageFilter.GaussianBlur(r/2))
    g=Image.composite(glatt,im.convert('RGB'),m); g.putalpha(im.getchannel('A')); return g
def quadrat(im):
    s=max(im.size); g=Image.new('RGBA',(s,s)); g.paste(im,((s-im.width)//2,(s-im.height)//2)); return g
def rahmen_c():
    im=Image.open(O+'UI_rahmen_c_2.png').convert('RGBA').crop((139,137,877,855)).resize((738,738),Image.LANCZOS); pergament(im).save(Z+'rahmen.png')
def pergament(im):
    """Das fast weisse Innere durchsichtig machen: Das Spiel legt seine eigene Farbe darunter."""
    a=np.asarray(im).copy(); hell=a[...,:3].min(2)>168
    lab,n=ndimage.label(hell); innen=lab==lab[im.height//2,im.width//2]
    innen=ndimage.binary_dilation(innen,iterations=2)
    weich=np.asarray(Image.fromarray((~innen*255).astype('uint8')).filter(ImageFilter.GaussianBlur(0.8)))
    a[...,3]=np.minimum(a[...,3],weich); return Image.fromarray(a,'RGBA')
A={'rahmen':rahmen_c,
 'rahmen_a':lambda:speichern(frei('UI_rahmen_a_2').resize((738,738),Image.LANCZOS),'../../entwuerfe/ui_rahmen_rund',738),
 'rahmen_b':lambda:speichern(frei('UI_rahmen_b_2').resize((738,738),Image.LANCZOS),'../../entwuerfe/ui_rahmen_brett',738),
 'brett':lambda:speichern(ruhig(frei('UI_brett_2')),'brett',640),
 'schild':lambda:speichern(frei('UI_schild_1'),'schild',900),
 'kaestchen':lambda:speichern(quadrat(frei('UI_kaestchen_2')),'kaestchen',128),
 'knauf':lambda:speichern(quadrat(frei('UI_knauf_2')),'knauf',128),
 'zu':lambda:speichern(quadrat(frei('UI_zu_1')),'zu',128),
 'blatt':lambda:speichern(quadrat(frei('UI_blatt_1')),'blatt',128)}
def angehakt():
    k=Image.open(Z+'kaestchen.png'); b=Image.open(Z+'blatt.png').resize((104,104),Image.LANCZOS)
    k.alpha_composite(b,(14,8)); k.save(Z+'kaestchen_an.png'); Image.new('RGBA',(32,32)).save(Z+'leer.png')
    p=Image.new('RGBA',(128,128)); ImageDraw.Draw(p).polygon([(18,38),(110,38),(64,98)],fill=(59,37,22,255)); p.save(Z+'pfeil.png')
def blass():
    b=Image.open(Z+'brett.png'); a=b.getchannel('A')
    g=Image.blend(b.convert('RGB'),Image.new('RGB',b.size,(240,229,203)),0.62); g.putalpha(a); g.save(Z+'brett_blass.png')
A['brett_blass']=blass
A['kaestchen_an']=angehakt
for k in (sys.argv[1].split(',') if len(sys.argv)>1 else A): A[k]()
