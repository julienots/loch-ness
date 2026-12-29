import {makeView} from './renderer.js'
import {start,step,objective,distance,sector,wrap,restore,endings,roles,shore,rocks,chapters,clamp} from './lake.js'
import {controls} from './input.js'
import {soundscape} from './sound.js'

const el=id=>document.getElementById(id)
const canvas=el('view'),hud=el('hud'),modal=el('modal'),content=el('content'),sound=soundscape()
const options={mute:false,calm:false,quality:0,music:true,hints:true}
const slot='nessie.1987.1'
let game=start(),view,mode='home',title=true,saved=false,lastTime=0,saveAt=0,bootMessage='',lost=false
let toastTimer,pendingPhoto,menu=[],scale=1,frames=0,elapsed=0,slow=0,fast=0
const input=controls(hud,()=>mode==='swim',back)
const labels=['Auto','Économie','Qualité']
function toast(message){
  clearTimeout(toastTimer)
  el('toast').textContent=message
  el('toast').hidden=false
  toastTimer=setTimeout(()=>el('toast').hidden=true,3100)
}
function write(key,value){
  try{localStorage.setItem(key,value);return true}
  catch{toast('Stockage indisponible. Partie en mémoire uniquement.');return false}
}
function save(){
  if(!saved)return
  const serial=JSON.stringify({v:1,g:game})
  try{
    const previous=localStorage.getItem(slot)
    if(previous)try{restore(JSON.parse(previous));write(slot+'.bak',previous)}catch{}
  }catch{}
  write(slot,serial)
  saveAt=game.t
}
function load(){
  try{
    const prefs=JSON.parse(localStorage.getItem(slot+'.opt')||'{}')
    for(const k in options)if(typeof prefs[k]===typeof options[k])options[k]=prefs[k]
    if(!labels[options.quality])options.quality=0
    for(const suffix of ['','.bak']){
      const s=localStorage.getItem(slot+suffix)
      if(!s)continue
      try{
        game=restore(JSON.parse(s))
        saved=true;saveAt=game.t
        if(suffix)bootMessage='Copie de secours restaurée.'
        return
      }catch{bootMessage='Sauvegarde illisible. Nouvelle partie disponible.'}
    }
  }catch{bootMessage='Stockage local indisponible.'}
}
function preferences(){
  write(slot+'.opt',JSON.stringify(options))
  el('audio').querySelector('use').setAttribute('href',options.mute?'#mute':'#sound')
  el('audio').setAttribute('aria-label',options.mute?'Activer le son':'Couper le son')
  sound.mute(options.mute)
  sound.music(options.music)
}
function changePage(next){
  mode=next
  document.body.dataset.mode=next
  el('home').hidden=next!=='home'
  hud.hidden=next!=='swim'
  modal.hidden=next==='home'||next==='swim'
  if(next!=='swim')input.reset()
}
function home(){
  title=true;menu=[]
  changePage('home');el('playLabel').textContent=saved?'Reprendre':'Jouer'
  sound.pause()
}
function resume(){
  if(lost)return
  title=false;menu=[]
  changePage('swim')
  sound.begin();sound.music(options.music)
  if(!saved){saved=true;save();radio(transmissions[0])}
  lastTime=performance.now()
}
function fresh(){
  game=start();saved=true;saveAt=0
  save();resume();radio(transmissions[0])
}
function label(tag,str){
  const node=document.createElement(tag);node.textContent=str;content.append(node);return node
}
function action(text,callback,hot=false){
  const b=label('button',text);b.className=hot?'hot':'wide';b.onclick=callback
}
function setting(name,text,fn){
  const row=label('div','');row.className='setting'
  const note=document.createElement('span');note.textContent=name;row.append(note)
  const b=document.createElement('button');b.textContent=text;row.append(b)
  if(!fn){b.replaceWith(document.createTextNode(text));return}
  b.onclick=()=>{fn();preferences();sound.pause();display('options')}
}
function back(){
  if(mode==='swim'){open('pause');return}
  if(mode==='home')return
  menu.pop()
  if(menu.length)display(menu.at(-1))
  else title?home():resume()
}
window.nessieBack=back
function open(page){
  if(mode==='swim'){save();sound.pause()}
  menu.push(page)
  display(page)
}
function display(page){
  changePage(page)
  content.replaceChildren()
  el('toast').hidden=true
  el('caption').textContent='Loch Ness  /  '+(page==='finish'?'11 octobre 1987':sector(game.p))
  if(page==='pause'){
    label('h2','En pause')
    action('Reprendre',resume,true)
    action('Carte du loch',()=>open('map'))
    action('Album',()=>open('album'))
    action('Commandes',()=>open('help'))
    action('Réglages',()=>open('options'))
    action('Écran titre',home)
  }
  if(page==='intro'||page==='help'){
    label('h2',page==='intro'?'Ils te cherchent':'Commandes')
    label('p','Tu es Nessie. À gauche, dirige ta nage. À droite, regarde autour de toi. Suis le losange doré ou explore librement.')
    label('p','↓ Plonge pour disparaître. ↑ Remonte pour respirer. La vague attire les regards. La double flèche te fait accélérer.')
    label('small','Clavier · ZQSD ou flèches · C plonger · E remonter · Maj accélérer · Espace diversion · Échap pause')
    action(page==='intro'?'Plonger':'Retour',page==='intro'?resume:back,true)
  }
  if(page==='map'){
    label('h2','Carte du loch')
    const map=label('canvas','');map.id='chart';map.width=820;map.height=410
    const ctx=map.getContext('2d')
    const xy=a=>[134+(a.z+548)*1.01,212-a.x*1.14]
    ctx.fillStyle='#817657';ctx.fillRect(0,0,820,410);ctx.beginPath()
    for(const side of [-1,1])for(let i=0;i<=642;i+=3){
      const z=side<0?-548+i:94-i
      ctx.lineTo(...xy({x:side*shore(z),z}))
    }
    ctx.closePath();ctx.fillStyle='#174451';ctx.fill()
    function dot(a,r,c){
      ctx.beginPath();ctx.arc(...xy(a),r,0,Math.PI*2);ctx.fillStyle=c;ctx.fill()
    }
    for(const [x,z,r] of rocks)dot({x,z},r,'#978566')
    for(const b of game.boats)dot(b,6,'#cb7451')
    ctx.fillStyle='#f9eed6';ctx.font='bold 23px system-ui'
    for(const [s,x,y] of [['Fort Augustus',34,48],['Foyers',386,58],['Dores',682,45],['Invermoriston',182,385],['Urquhart',534,365]])ctx.fillText(s,x,y)
    const goal=objective(game)
    if(goal)dot(goal,13,'#ffb13c')
    dot(game.p,11,'#ffffff')
    label('small','Blanc · Nessie     Or · Cap     Rouille · Bateaux')
    label('p',goal?goal.name+' — '+goal.text:'Exploration libre')
    action('Retour',back,true)
  }
  if(page==='options'){
    label('h2','Réglages')
    setting('Son',options.mute?'Coupé':'Actif',()=>options.mute=!options.mute)
    setting('Musique',options.music?'Oui':'Non',()=>options.music=!options.music)
    setting('Graphismes',labels[options.quality],()=>{
      options.quality=(options.quality+1)%3
      scale=[1,.67,1][options.quality];view.resize(scale)
    })
    setting('Difficulté',options.calm?'Promenade':'Traque',()=>options.calm=!options.calm)
    setting('Aide à la nage',options.hints?'Oui':'Non',()=>options.hints=!options.hints)
    action('Commandes',()=>open('help'))
    if(saved)action('Nouvelle partie',()=>open('confirm'))
    action('Crédits',()=>open('credits'))
  }
  if(page==='confirm'){
    label('h2','Recommencer ?')
    label('p','Cette action remplace ta progression et ton album.')
    action('Garder ma partie',back,true);action('Recommencer',fresh)
  }
  if(page==='credits'){
    label('h2','Nessie — Hors champ')
    label('p','Une fiction inspirée des recherches sonar d’octobre 1987. Les personnages et leurs rencontres sont imaginaires.')
    label('p','Jeu original du projet julienots / loch-ness. Paysages, modèles et musique générés par le jeu.')
    label('small','Three.js · MIT | Anton et IBM Plex Mono · SIL Open Font License. Licences incluses dans le fichier du jeu.')
    action('Retour',back)
  }
  if(page==='album'){
    label('h2','Album de la traque')
    label('p',game.album.length?'Les photos signalées sur le loch.':'Aucun cliché pour le moment. Sors le cou près de la barque et reste dans le cadre pour te faire photographier.')
    for(const f of game.album.slice().reverse()){
      if(typeof f.picture==='string'&&f.picture.startsWith('data:image/jpeg;base64,')){
        const photo=label('img','')
        photo.src=f.picture;photo.alt='Nessie à '+f.place
        photo.className='photo'+(f.sharp?'':' blurred')
      }
      setting('J'+f.day+' · '+f.place+' · '+roles[f.role],f.sharp?'Portrait net':'Silhouette')
    }
    label('h2','Exploits')
    for(const [id,title,help] of [['ghost','Fantôme','Nage sous une barque.'],['trick','Farceur','Crée une vague puis éloigne-toi sous l’eau.'],['star','Vedette','Laisse prendre un portrait net.']]){
      setting(title,game.badges.includes(id)?'Obtenu':help)
    }
    if(game.ending!==null)label('p',endings[game.ending][1])
    action('Retour',back,true)
  }
  if(page==='finish'){
    const [name,headline,body]=endings[game.ending]
    label('h2',name);label('p',headline);label('p',body)
    label('small','FIN · NESSIE — HORS CHAMP')
    action('Nager librement',resume,true)
    action('Voir mon album',()=>open('album'))
    action('Crédits',()=>open('credits'))
  }
  modal.firstElementChild.scrollTop=0
}
const transmissions=[
  'Calum · Tu as vu les remous près du thermos ?',
  'Douglas · Tout le monde au château. Gardez le doigt sur le déclencheur.',
  'Isla · Papa, s’il est là, tu crois qu’il nous regarde aussi ?',
  'Moira · Moteurs au ralenti. On commence les mesures.',
  'Douglas · Ce truc avec le long cou près de la rive… ça bouge !',
  'Moira · La pluie brouille les relevés. Reprenez la passe.',
  'Calum · Silence sur le canal. Même les mouettes se taisent.',
  'Moira · Gardez la ligne. On ratisse toute la fosse.',
  'Isla · Garde les jumelles, papa. Celle-là, je veux la voir de mes yeux.'
]
let radioUntil=0
function radio(message,seconds=4){
  el('radio').textContent=message
  radioUntil=game.t+seconds
}
function event(type,data){
  sound.cue(type)
  if(type==='spot'&&game.t>radioUntil)radio(['Isla · Papa, derrière toi !','Touristes · Là, la tête !','Moira · Contact visuel.','Douglas · Reste comme ça…'][data.role],2.7)
  if(type==='lost'&&game.t>radioUntil)radio(['Calum · J’aurais juré qu’elle était là.','Touristes · C’était juste une vague ?','Moira · On a perdu le contact.','Douglas · J’ai photographié de l’eau !'][data.role],2.8)
  if(type==='award'){toast('Exploit · '+data);save()}
  if(type==='photo'){if(game.album.includes(data))pendingPhoto=data;toast(roles[data.role]+' · '+(data.sharp?'Portrait net !':'Silhouette floue'));save()}
  if(type==='wave')toast(game.p.depth<2?'Diversion · Change de cap !':'Grondement sous-marin')
  if(type==='sonar')toast('Contact sonar · Plonge ou change de cap')
  if(type==='next'){
    toast('Jour '+game.day+' · '+objective(game).name);radio(transmissions[game.stage],5);save()
  }
  if(type==='finish')open('finish')
}
function ui(pos){
  const {p,boats,stage,t}=game,goal=objective(game)
  el('day').textContent=sector(p)+' · '+(8+game.day)+' oct. 1987'
  el('quest').textContent=goal?.name||'Nage libre'
  el('hint').textContent=goal?.text||'Le loch est à toi.'
  el('metres').textContent=p.depth<.45?'Surface':p.depth.toFixed(1)+' m'
  el('oxygen').style.width=(p.air*100)+'%'
  const risk=Math.max(...boats.map(b=>b.attention))
  const lock=Math.max(...boats.map(b=>b.lock))
  el('alert').textContent=game.rising?'Remontée':p.air<.22?'Reprends de l’air':lock>.02?'Photo '+Math.floor(lock*100)+' %':risk>.74?'Repérée':risk>.16?'Recherche':''
  el('objective').hidden=true;el('compass').textContent=''
  if(goal){
    const metres=Math.round(distance(p,goal))+' m'
    if(pos.inFront&&Math.abs(pos.x)<.85&&Math.abs(pos.y)<.69){
      const marker=el('objective')
      marker.hidden=false
      marker.style.left=(50+pos.x*50)+'%'
      marker.style.top=(50-pos.y*50)+'%'
      marker.lastElementChild.textContent=metres
    }else{
      const angle=wrap(Math.atan2(goal.x-p.x,p.z-goal.z)-p.yaw)
      el('compass').textContent=Math.abs(angle)<.35?'↑ '+metres:angle>0?metres+'  ▶':'◀  '+metres
    }
  }
  el('helper').textContent=game.arrived&&stage===8?'Dernier passage · '+Math.ceil(4-game.hold)+' s':
    game.arrived&&[3,4,6,7].includes(stage)?['Descends à 5 m','Frappe avec la queue','Ralentis','Plonge à 2 m'][[3,4,6,7].indexOf(stage)]:
    options.hints&&t<12?'À gauche, nage · À droite, plonge ou remonte':options.hints&&t<20?'Fais une vague puis disparais sous l’eau':''
  hud.querySelector('[data-move=splash]').style.opacity=game.cool>0?.36:1
  el('radio').hidden=t>=radioUntil||!el('toast').hidden
  el('helper').hidden=!el('radio').hidden
  sound.update(t,p.depth,risk)
}
function frame(now){
  requestAnimationFrame(frame)
  if(lost||document.hidden||!['swim','home'].includes(mode))return
  const interval=now-lastTime
  if(interval<1000/(mode==='home'?24:30)-1.4)return
  lastTime=now
  const dt=clamp(interval/1000,.001,.1)
  let turn=0
  if(mode==='swim'){
    const move=input.read(dt);turn=move.turn
    const n=Math.ceil(dt*60)
    for(let i=0;i<n&&mode==='swim';i++){step(game,move,dt/n,event,options.calm);move.splash=false}
    if(game.t-saveAt>8)save()
    if(!options.quality){
      elapsed+=interval;frames++
      if(elapsed>2400){
        const rate=frames*1000/elapsed
        slow=rate<25?slow+1:0;fast=rate>29?fast+1:0
        const next=clamp(scale+(slow>=2?-.12:fast>=5?.06:0),.59,1)
        if(next!==scale){scale=next;view.resize(scale);slow=fast=0}
        elapsed=frames=0
      }
    }
  }
  const pos=view.draw(game,title,dt,input.look,turn,options.quality===1||scale<.93)
  if(pendingPhoto&&!title){
    pendingPhoto.picture=view.photograph(pendingPhoto.boat)
    pendingPhoto=null;save()
  }
  if(mode==='swim')ui(pos)
}
function pause(){
  if(mode==='swim')open('pause')
  input.reset();sound.pause()
}
window.nessiePause=pause
window.addEventListener('blur',pause)
window.addEventListener('pagehide',pause)
document.addEventListener('visibilitychange',()=>{if(document.hidden)pause()})
function reportError(){
  if(lost||!el('boot').hidden)return
  pause()
  el('boot').hidden=false
  el('boot').textContent='Le rendu a été interrompu.'
  const b=document.createElement('button')
  b.textContent='Relancer';b.onclick=()=>location.reload();el('boot').append(b)
}
window.addEventListener('error',reportError)
window.addEventListener('unhandledrejection',reportError)
document.addEventListener('contextmenu',e=>e.preventDefault())
function init(){
  load()
  view=makeView(canvas)
  if(options.quality===1)view.resize(scale=.67)
  canvas.addEventListener('webglcontextlost',e=>{e.preventDefault();lost=true;pause();toast('Rendu interrompu, récupération en cours…')})
  canvas.addEventListener('webglcontextrestored',()=>location.reload())
  addEventListener('resize',()=>{input.reset();view.resize()})
  el('start').onclick=()=>{saved?resume():open('intro')}
  el('close').onclick=back
  el('audio').onclick=()=>{options.mute=!options.mute;preferences()}
  for(const b of document.querySelectorAll('button[data-page]'))b.onclick=()=>open(b.dataset.page)
  home()
  if(options.mute)preferences()
  if(bootMessage)toast(bootMessage)
  view.draw(game,true,.01,input.look,0)
  el('boot').hidden=true
  requestAnimationFrame(frame)
}
try{init()}catch(error){
  console.error(error)
  el('boot').textContent='Initialisation impossible. Vérifie que WebGL 2 est actif.'
  const b=document.createElement('button');b.textContent='Réessayer';b.onclick=()=>location.reload();el('boot').append(b)
}
