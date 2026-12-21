from pathlib import Path
from array import array
import math, random, wave
S=22050
out=Path('assets/audio/bairro')
out.mkdir(parents=True,exist_ok=True)
random.seed(73)
def dump(n,a,loop=False):
 m=max(map(abs,a)) or 1
 gain=(14800 if loop else 19200)/m
 for i in range(80):a[i]*=i/80;a[-1-i]*=i/80
 with wave.open(str(out/(n+'.wav')),'wb') as w:
  w.setparams((1,2,S,0,'NONE','not compressed'))
  w.writeframes(array('h',(round(v*gain) for v in a)).tobytes())
def tone(a,at,length,hz,vol=1,style=0,sweep=0):
 base=int(at*S);l=int(length*S)
 for i in range(l):
  t=i/S;u=i/l;env=min(1,i/170,(l-i)/500)*(1-u)**(1 if style==2 else 2)
  x=math.tau*t*(hz+sweep*u*.5)
  v=math.sin(x)
  if style==1:v+=.32*math.sin(2*x)+.14*math.sin(3*x)
  if style==2:v+=.07*math.sin(3*x);env*=min(1,t*15)
  if style==3:v+=.5*math.sin(2.02*x)+.14*math.sin(4.1*x)
  if style==4:v=math.tanh(2*(v+.64*math.sin(2*x)+.45*math.sin(4*x)))
  a[(base+i)%len(a)]+=v*vol*env
def noise(a,at,length,vol,alpha=.4):
 z=0;l=int(length*S)
 for i in range(l):
  z+=alpha*(random.uniform(-1,1)-z);a[(int(at*S)+i)%len(a)]+=z*vol*math.sin(math.pi*i/l)**.7
def hz(n):return 440*2**((n-69)/12)
scores=[
 ('quarto',80,2,[60,57,53,55],[72,76,79,83,81,79,76,74],[0,3,6,9,12,14]),
 ('cozinha',100,1,[53,55,52,57],[69,72,76,74,71,67,72,69],[0,2,5,7,10,13]),
 ('rua',112,1,[62,55,60,57],[74,77,81,79,76,74,72,69],[0,2,4,7,9,12,14]),
 ('venda',120,3,[60,65,62,55],[76,79,81,84,83,79,74,72],[0,3,4,6,10,12]),
 ('brincar',132,3,[57,53,60,55],[81,79,76,72,74,76,79,74],[0,2,3,6,8,10,13,15])]
for name,bpm,voice,roots,mel,seq in scores:
 beat=60/bpm;a=[0.] * round(S*beat*32)
 for bar in range(8):
  root=roots[bar%4];t0=bar*beat*4;third=3 if root%12 in (2,4,9) else 4
  for q in range(4):
   t=t0+beat*q
   tone(a,t,beat*.9,hz(root-12+(7 if q%2 else 0)),.36,2)
   for note in [root+third,root+7]:tone(a,t+beat*(.5 if voice!=2 else .25),beat*.62,hz(note),.13,voice)
   if name!='quarto':
    noise(a,t+beat*.49,.08,.10,.66)
    if q in (0,2):tone(a,t,.16,110,.23,0,-65)
  for j,p in enumerate(seq):
   if bar==7 and p>8:continue
   n=mel[(j+bar*2+(1 if bar>=4 else 0))%8]
   if bar==7 and p>=6:n=72
   tone(a,t0+beat*p*.25,beat*(1.2 if voice==2 else .85),hz(n),.35,voice)
 dump('musica_'+name,a,True)
for name in ['latido','galinha','vassoura','tv_canal','poca','figurinha','missao','gol','bolha','panela','chuva','armario']:
 a=[0.] * int(S*(6 if name=='chuva' else 1.1))
 if name=='latido':
  for t in [0,.39]:tone(a,t,.11,195,1,4,230);tone(a,t+.063,.22,384,.85,4,-230);noise(a,t,.21,.75)
 if name=='galinha':
  for t,h in [(0,570),(.14,630),(.29,530),(.53,720)]:
   tone(a,t,.15 if t<.5 else .4,h,.9,4,-290);noise(a,t,.13,.33)
 if name=='vassoura':
  for t in [0,.51]:noise(a,t,.38,1,.34);noise(a,t+.15,.15,.33,.95)
 if name=='tv_canal':noise(a,.025,.35,.8,1);tone(a,.01,.06,940,.5);tone(a,.33,.25,156,.1)
 if name=='poca':
  noise(a,0,.38,1)
  for i in range(19):tone(a,random.random()*.36,.1,random.randrange(370,950),.2,0,390)
 if name=='chuva':
  for i in range(12):noise(a,i*.5,1.45,1,.47)
  for i in range(500):noise(a,random.random()*6,.05,random.random()*.56,.86)
 if name=='bolha':tone(a,0,.14,440,1,0,1260)
 if name=='gol':tone(a,0,.18,174,1,4,-110);noise(a,0,.17,.9)
 if name=='panela':
  for t in [0,.29,.62]:tone(a,t,.35,524,.3,3);noise(a,t,.14,.4)
 if name=='armario':tone(a,0,.34,465,.27,1,-230);noise(a,.2,.24,.6,.15);tone(a,.38,.16,101,.45)
 if name in ('missao','figurinha'):
  for i,n in enumerate([72,76,79,84] if name=='missao' else [76,81]):tone(a,.103*i,.55,hz(n),.7,3)
 dump('sfx_'+name,a,name=='chuva')
