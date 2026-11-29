import sys
from PIL import Image
out = sys.argv[1]
N = 16  # logical grid, scaled 2x -> 32px sprites

def new(): return {}
def rect(g, x0, y0, x1, y1, c):
    for y in range(y0, y1+1):
        for x in range(x0, x1+1): g[(x,y)] = c
def px(g, pts, c):
    for p in pts: g[p] = c

def outline(g, col=(30,24,34)):
    o = dict(g)
    for (x,y) in g:
        for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)):
            q=(x+dx,y+dy)
            if q not in g and 0<=q[0]<N and 0<=q[1]<N: o[q]=col
    return o

SKIN=(240,200,160); EYE=(40,30,40)
def base(skin, outfit, outfit2, legs, boots):
    g=new()
    rect(g,5,3,10,7,skin)                 # head
    rect(g,4,8,11,11,outfit)              # torso
    rect(g,4,11,11,11,outfit2)            # belt
    rect(g,3,8,3,10,skin); rect(g,12,8,12,10,skin)  # arms
    rect(g,5,12,6,13,legs); rect(g,9,12,10,13,legs)
    rect(g,5,14,6,14,boots); rect(g,9,14,10,14,boots)
    px(g,[(6,5),(9,5)],EYE)
    return g

def adventurer():
    g=base(SKIN,(70,120,70),(110,70,40),(90,70,50),(60,40,30))
    rect(g,5,2,10,3,(110,70,40)); px(g,[(5,4),(10,4)],(110,70,40))  # short brown hair
    rect(g,13,5,13,9,(200,205,215)); px(g,[(13,4)],(235,235,245))   # sword blade
    rect(g,12,10,14,10,(140,100,40)); px(g,[(13,11)],(110,70,40))   # guard/hilt
    return g

def longhair():
    g=base(SKIN,(150,60,90),(240,200,90),(70,60,90),(50,40,60))
    H=(230,200,90)
    rect(g,5,2,10,3,H); rect(g,4,3,4,10,H); rect(g,11,3,11,10,H)  # long blonde hair
    px(g,[(5,4),(10,4)],H)
    rect(g,13,6,13,10,(150,100,50)); px(g,[(13,5)],(200,205,215))  # dagger/bow stub
    return g

def wizard():
    g=base(SKIN,(80,70,160),(240,200,90),(80,70,160),(50,40,60))
    rect(g,4,8,11,14,(80,70,160)); rect(g,4,11,11,11,(240,200,90))  # long robe
    px(g,[(5,14),(6,14),(9,14),(10,14)],(60,50,130))
    rect(g,5,3,10,3,(80,70,160)); rect(g,4,3,11,3,(60,50,130))     # brim
    rect(g,5,2,10,2,(80,70,160)); rect(g,6,1,9,1,(80,70,160)); rect(g,7,0,8,0,(80,70,160))
    px(g,[(8,2)],(240,200,90))
    rect(g,5,4,10,7,SKIN); px(g,[(6,5),(9,5)],EYE)
    rect(g,6,7,9,9,(230,230,235))                                   # long beard
    rect(g,13,3,13,12,(120,80,40)); px(g,[(13,2),(12,2),(14,2)],(120,220,240))  # staff
    return g

def demon():
    R=(190,50,60)
    g=base(R,(50,40,60),(200,160,60),(50,40,60),(30,25,35))
    rect(g,5,3,10,7,R); px(g,[(6,5),(9,5)],(255,230,80))
    px(g,[(5,2),(4,1),(10,2),(11,1)],(235,225,200))                 # horns
    rect(g,3,8,3,10,R); rect(g,12,8,12,10,R)
    rect(g,6,7,9,7,(150,35,45))                                     # mouth shade
    px(g,[(12,12),(13,12),(13,13),(14,13),(14,12)],R)               # tail
    return g

def werewolf():
    F=(130,110,95); L=(190,170,150)
    g=new()
    rect(g,4,3,11,7,F)                                              # head
    px(g,[(4,2),(5,1),(5,2),(10,1),(10,2),(11,2)],F)                # ears
    rect(g,6,6,9,8,L); px(g,[(7,7),(8,7)],(40,30,40))               # snout+nose
    px(g,[(5,5),(10,5)],(255,60,40))                                # red eyes
    rect(g,3,8,12,12,F); rect(g,6,9,9,11,L)                         # broad chest
    rect(g,2,9,2,12,F); rect(g,13,9,13,12,F)                        # arms
    px(g,[(1,12),(2,13),(13,13),(14,12)],(235,230,220))             # claws
    rect(g,4,12,6,14,F); rect(g,9,12,11,14,F)
    px(g,[(4,14),(5,14),(10,14),(11,14)],(80,65,55))
    return g

chars={'adventurer':adventurer,'long_hair':longhair,'wizard':wizard,'demon':demon,'werewolf':werewolf}
sheet=Image.new('RGBA',(32*len(chars)*8//8*1,32),(0,0,0,0))
prev=Image.new('RGBA',(len(chars)*(32*6+16)+16,32*6+32),(60,70,60,255))
for i,(n,f) in enumerate(chars.items()):
    g=outline(f())
    im=Image.new('RGBA',(N,N),(0,0,0,0))
    for (x,y),c in g.items():
        if 0<=x<N and 0<=y<N: im.putpixel((x,y),c+(255,) if len(c)==3 else c)
    im=im.resize((32,32),Image.NEAREST)
    im.save(f'{out}/{n}.png')
    prev.paste(im.resize((192,192),Image.NEAREST),(16+i*(192+16),16),im.resize((192,192),Image.NEAREST))
prev.save(f'{out}/preview.png')
