"""Builds the layered Apple TV icon and the top shelf pictures. Called by make_art.sh."""
import json,subprocess,sys
from pathlib import Path
CAT=Path(sys.argv[1]); A=Path(sys.argv[2]); B=CAT/'AppIconTV.brandassets'; INFO={'author':'xcode','version':1}
def w(p,o): p.mkdir(parents=True,exist_ok=True); (p/'Contents.json').write_text(json.dumps({**o,'info':INFO},indent=1))
def m(*a): subprocess.check_call(['magick',*map(str,a)])
seal=CAT/'Sprites.spriteatlas/wobby_happy.imageset/wobby_happy.png'; crown=CAT/'Sprites.spriteatlas/acc_crown.imageset/acc_crown.png'
def layer(kind,x,y,out):
    if kind=='Back': m(A/'bg_far.webp','-resize',f'{x}x{y}^','-gravity','center','-extent',f'{x}x{y}','-alpha','off',out)
    else:
        s=int(x*.74); m('-size',f'{x}x{y}','xc:none','(',seal,'-resize',f'{s}x',')','-gravity','center','-geometry',f'+0+{int(y*.07)}','-composite',
          '(',crown,'-resize',f'{int(s*.176)}x','-background','none','-rotate','6',')','-geometry',f'+{int(s*.28)}{int(y*.07-s*.507*.515):+d}','-composite',f'PNG32:{out}')
def stack(name,sizes):
    d=B/f'{name}.imagestack'; w(d,{'layers':[{'filename':f'{k}.imagestacklayer'} for k in('Front','Back')]})
    for k in('Front','Back'):
        w(d/f'{k}.imagestacklayer',{}); c=d/f'{k}.imagestacklayer/Content.imageset'; im=[]
        c.mkdir(parents=True,exist_ok=True)
        for sc,x,y in sizes: layer(k,x,y,c/f'{k}{sc}.png'); im.append({'idiom':'tv','scale':sc,'filename':f'{k}{sc}.png'})
        w(c,{'images':im})
def shelf(name,sizes):
    d=B/f'{name}.imageset'; d.mkdir(parents=True,exist_ok=True); im=[]
    for sc,x,y in sizes: m(A/'tv_wide.webp','-gravity','center','-crop','1240x400+0+0','+repage','-resize',f'{x}x{y}^','-gravity','center','-extent',f'{x}x{y}','-alpha','off','-quality','88',d/f's{sc}.jpg'); im.append({'idiom':'tv','scale':sc,'filename':f's{sc}.jpg'})
    w(d,{'images':im})
stack('App Icon - App Store',[('1x',1280,768)]); stack('App Icon',[('1x',400,240),('2x',800,480)])
shelf('Top Shelf Image Wide',[('1x',2320,720),('2x',4640,1440)]); shelf('Top Shelf Image',[('1x',1920,720),('2x',3840,1440)])
w(B,{'assets':[{'filename':'App Icon - App Store.imagestack','idiom':'tv','role':'primary-app-icon','size':'1280x768'},{'filename':'App Icon.imagestack','idiom':'tv','role':'primary-app-icon','size':'400x240'},{'filename':'Top Shelf Image Wide.imageset','idiom':'tv','role':'top-shelf-image-wide','size':'2320x720'},{'filename':'Top Shelf Image.imageset','idiom':'tv','role':'top-shelf-image','size':'1920x720'}]})
