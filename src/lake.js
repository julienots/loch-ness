// The pilot only receives observations. X east, Y up, Z north. Units are metres and seconds.
export const clamp=(v,l,h)=>Math.max(l,Math.min(h,v))
export const mix=(a,b,t)=>a+(b-a)*t
export const distance=(a,b)=>Math.hypot(a.x-b.x,a.z-b.z)
export const wrap=a=>Math.atan2(Math.sin(a),Math.cos(a))
export const sector=p=>p.z>-40?'Dores':p.z>-167?'Urquhart':p.z>-295?(Math.abs(p.x)<38?'Grande fosse':'Foyers'):p.z>-417?'Invermoriston':'Fort Augustus'
export const shore=z=>98+12*Math.sin(z*.038)+9*Math.sin(z*.091)
export const bed=(x,z)=>-Math.min(25+8*Math.cos(z*.036)*Math.cos(x*.033), (shore(z)-Math.abs(x))*.59, (94-z)*.55, (z+548)*.55)
export const rocks=[[-14,23,8],[36,1,7],[-58,-73,11],[-70,-125,9],[30,-193,13],[71,-214,7],[-38,-330,9],[-64,-375,11],[43,-475,11],[15,-21,6]]
export const barriers=[...rocks,[49,-55,14],[64,-63,10],[80,-63,10],[94,-63,10],[-82,-107,14],
  [36,87,7],[-77,-482,7],[83,-230,7],[-90,-334,7],[-53,94,7]]
export function blocked(a,b){
  const u=b.x-a.x,v=b.z-a.z
  for(const [x,z,r] of barriers){
    const t=clamp(((x-a.x)*u+(z-a.z)*v)/(u*u+v*v||1),0,1)
    if(Math.hypot(a.x+t*u-x,a.z+t*v-z)<r) return true
  }
  return false
}
function contain(p,pad){
  p.z=clamp(p.z,-548+pad,94-pad)
  for(const [x,z,r] of barriers){
    const d=Math.hypot(p.x-x,p.z-z)
    if(d<r+pad){p.x=x+(d?(p.x-x)/d:1)*(r+pad);p.z=z+(d?(p.z-z)/d:0)*(r+pad)}
  }
  const bank=shore(p.z)-pad
  p.x=clamp(p.x,-bank,bank)
}
export const chapters=[
  ['Le thermos rouge','Passe près de la barque et gagne la bouée de Dores.',0,18,0],
  ['Tous du même côté','Franchis la baie sous les fenêtres du château.',-55,-99,1],
  ['La dernière vue','Rejoins le ponton d’Isla avant la nuit.',33,61,0],
  ['Le papier qui tremble','Traverse le faisceau à plus de 5 m de fond.',-6,-164,2],
  ['Un cou de bois','Crée une diversion près du bois flotté.',-57,-354,3],
  ['Les lampes de Foyers','Rejoins la rivière sous la pluie.',60,-238,4],
  ['À l’arrêt','Glisse sans sillage entre les péniches.',-12,-485,5],
  ['Le grand ratissage','Franchis la ligne de sonars en plongée.',-5,-262,6],
  ['Hors champ','Reviens à Dores. Montre-toi ou reste cachée.',0,39,0]
]
export const endings=[
  ['Eau calme','« Trois jours à regarder la pluie »','Les équipages rentrent au port. Le loch garde son secret.'],
  ['Entre nous','« Elle a baissé son appareil »','Isla te laisse le thermos rouge sur le ponton. Elle gardera ta photo pour elle.'],
  ['La une','« Le monstre existe ! »','Au matin, les premières voitures s’arrêtent le long de la rive. Ta légende vient de changer.']
]
export const roles=['Isla & Calum','Touristes','Moira · Sonar','Douglas · Presse']
export const spawns=[[2,30,0],[-46,-105,1],[-12,-180,2],[-50,-339,3],[45,-243,3],[-25,-476,1],[-5,-278,2],[42,-270,2],[-50,-265,2]]
export function crew([x,z,role],id){
  return {x,z,home:{x,z},role,id,heading:Math.PI,focus:id===0?0:Math.PI,attention:0,seen:0,
    mode:'veille',target:null,lock:0,shutter:0,ping:id*.6,lastPhoto:-99,course:0}
}
export function hear(b,obs,now){
  if(b.target&&b.target.at>obs.at || now-obs.at>10) return
  b.target={...obs}
  b.attention=clamp(b.attention+obs.weight,0,1)
  b.mode=obs.type==='vue'?'contact':'recherche'
}
export function pilot(b,t,dt){
  if(b.target&&t-b.target.at>11){b.target=null;b.mode='veille'}
  const goal=b.target||b.home
  const d=distance(b,goal), angle=Math.atan2(goal.x-b.x,b.z-goal.z)
  const age=b.target?t-b.target.at:100
  if(age>1) b.attention=Math.max(0,b.attention-dt*.11)
  const restingLook=b.id===0&&t<3?0:Math.PI+Math.sin(t*.38+b.id)*1.1
  const sweep=age>1.3&&d<14 ? Math.sin(t*1.35)*1.5:0
  b.focus+=clamp(wrap((b.target?angle+sweep:restingLook)-b.focus),-dt*2,dt*2)
  if(age>1.3&&b.target)b.mode='recherche'
  const go=d>(b.target?8:3)
  if(go)b.heading+=clamp(wrap(angle-b.heading),-dt*.7,dt*.7)
  const speed=(go?1:0)*(b.role===3?6:3)*Math.max(0,Math.cos(angle-b.heading))
  b.x+=Math.sin(b.heading)*speed*dt
  b.z-=Math.cos(b.heading)*speed*dt
  b.course=speed
  contain(b,4)
}
export function perceive(b,p,t,fog=1){
  const d=distance(b,p)
  if(d>75*fog||p.depth>.85||blocked(b,p))return null
  const exposure=1-clamp(p.depth/.85,0,1)
  const range=(b.role===3?68:52)*fog*(.24+.76*exposure)
  const delta=Math.abs(wrap(Math.atan2(p.x-b.x,b.z-p.z)-b.focus))
  if(d>range||delta>(b.role===3?1:1.28))return null
  return {type:'vue',x:p.x,z:p.z,at:t,weight:.14,clear:exposure>.65&&d<range*.68&&Math.abs(p.speed)<6.5}
}
export function ending(album,isla=false,others=0){
  if(album.some(f=>f.sharp&&f.role!==0)||others+Number(isla)>1)return 2
  if(isla||album.some(f=>f.sharp&&f.role===0))return 1
  return 0
}
export function start(){
  return {p:{x:0,z:49,yaw:0,speed:0,depth:0,air:1,energy:1},t:0,boats:spawns.map(crew),
    radio:[],stage:0,day:1,album:[],badges:[],cool:0,markers:[],best:0,hold:0,ending:null,arrived:false}
}
export function objective(g){
  const c=chapters[g.stage]
  return c&&{x:c[2],z:c[3],text:c[1],name:c[0]}
}
export function step(g,input,dt,emit,calm=false){
  const {p,boats}=g
  g.t+=dt
  const t=g.t
  const award=(id,title)=>{
    if(!g.badges.includes(id)){g.badges.push(id);emit('award',title)}
  }
  p.yaw=wrap(p.yaw+input.turn*dt*(1.9-.04*Math.abs(p.speed)))
  if(p.energy<.035)p.tired=true
  if(p.energy>.35)p.tired=false
  const sprint=input.dash&&!p.tired&&input.forward>=0
  const velocity=sprint?12:input.dash&&p.tired?6:input.forward*(input.forward>=0?6:2.4)
  p.energy=clamp(p.energy+dt*(sprint?-.29:.12),0,1)
  p.speed=mix(p.speed,velocity,1-Math.exp(-dt*2.7))
  p.x+=Math.sin(p.yaw)*p.speed*dt
  p.z-=Math.cos(p.yaw)*p.speed*dt
  contain(p,2.4)
  p.depth=clamp(p.depth+dt*((p.air<=.08||g.rising)?-6:input.dive*4.8),0,Math.max(0,-bed(p.x,p.z)-1.3))
  if(p.air<=.08)g.rising=true
  if(p.air>=.98)g.rising=false
  p.air=clamp(p.air+dt*(p.depth<.45?.52:calm?-.009:-.019),0,1)
  g.cool=Math.max(0,g.cool-dt)
  const signal=(type,range)=>{
    const obs={type,x:p.x,z:p.z,at:t,weight:type==='vague'?.68:.33}
    g.markers.push(obs)
    for(const b of boats)if(distance(b,p)<range&&!blocked(b,p)&&(b.mode!=='contact'||type==='vague'))hear(b,obs,t)
  }
  if(input.splash&&g.cool===0){
    g.cool=4
    signal('vague',p.depth>2?25:60)
    emit('wave')
  }
  if(Math.abs(p.speed)>4.1&&p.depth<.85&&t-(g.lastWake??-1)>.55){
    signal('sillage',27)
    g.lastWake=t
  }
  g.markers=g.markers.filter(m=>t-m.at<6)
  g.radio=g.radio.filter(msg=>{
    if(msg.when>t)return true
    for(const b of boats)if(b.id!==msg.from&&distance(b,msg.obs)<120&&b.mode!=='contact')hear(b,msg.obs,t)
    return false
  })
  const fog=(g.stage===5?.68:1)*(calm?.7:1)
  for(const b of boats){
    b.shutter=Math.max(0,b.shutter-dt)
    const d=distance(b,p)
    if(b.role===2){
      if(g.stage===7&&b.id>=6)b.home.z=-278+Math.sin(t*.095)*19
      b.ping-=dt
      if(b.ping<=0){
        b.ping=calm?8:5
        if(d<70)emit('ping')
        if(d<38&&p.depth<15&&Math.abs(b.x-p.x)<12&&!blocked(b,p)){
          hear(b,{x:p.x+Math.sin(t)*5,z:p.z+Math.cos(t)*5,type:'sonar',at:t,weight:.75},t)
          emit('sonar')
        }
      }
    }
    const sight=perceive(b,p,t,fog)
    if(sight){
      if(b.mode!=='contact')emit('spot',b)
      hear(b,sight,t)
      b.seen=t
      if(t-(b.broadcast??-10)>4){
        g.radio.push({from:b.id,when:t+2.6,obs:{...sight,type:'radio',weight:.45}})
        b.broadcast=t
      }
      if(b.role!==2&&t-b.lastPhoto>10){
        b.lock+=dt*(calm?.45:b.role===3?1.12:.7)
        if(b.lock>=1){
          b.lock=0;b.lastPhoto=t;b.shutter=.5
          const record={id:Math.round(t*1000)+'-'+b.id,place:sector(p),day:g.day,role:b.role,boat:b.id,sharp:sight.clear}
          if(!g.album.some(x=>x.role===record.role&&x.sharp===record.sharp&&x.place===record.place))g.album.push(record)
          emit('photo',record)
          if(record.sharp)award('star','Vedette')
        }
      }
    }else{
      b.lock=Math.max(0,b.lock-dt*1.4)
      if(b.mode==='contact'&&t-b.seen>1.3)emit('lost',b)
      if(b.target?.type==='vague'&&t-b.target.at>2&&d<75&&distance(p,b.target)>6)award('trick','Farceur')
    }
    pilot(b,t,dt)
    if(d<3.6&&p.depth>1.7)award('ghost','Fantôme')
  }
  const goal=objective(g)
  if(!goal){g.arrived=false;return}
  const near=distance(p,goal)<13
  const valid=near&&(g.stage!==3||p.depth>=5)&&(g.stage!==4||g.cool>0)
    &&(g.stage!==6||Math.abs(p.speed)<4)&&(g.stage!==7||p.depth>2)
  g.arrived=near
  g.hold=valid?g.hold+dt:0
  if(g.hold>(g.stage===8?4:.25)){
    g.hold=0
    g.stage++
    g.day=Math.min(3,1+Math.floor(g.stage/3))
    if(g.stage===9){
      g.ending=ending(g.album,boats[0].seen>0&&t-boats[0].seen<4,boats.slice(1).filter(b=>t-b.seen<4).length)
      emit('finish')
    }else emit('next')
  }
}
export function restore(saved){
  if(saved?.v!==1||!Number.isInteger(saved.g?.stage)||saved.g.stage<0||saved.g.stage>9)throw Error('Sauvegarde illisible')
  const g=saved.g,base=start()
  const check=(a,b)=>Object.keys(b).every(k=>typeof b[k]!=='number'||Number.isFinite(a?.[k]))
  if(g.ending!==null&&!endings[g.ending]||g.stage===9&&g.ending===null)throw Error('Épilogue invalide')
  if(!check(g,base)||!check(g.p,base.p)||!['radio','markers','album','badges','boats'].every(k=>Array.isArray(g[k]))||
    g.boats.length!==base.boats.length||g.boats.some((b,i)=>!check(b,base.boats[i])||!check(b.home,base.boats[i].home)||b.target&&!check(b.target,{x:0,z:0,at:0}))||
    g.album.some(a=>!a||!roles[a.role]||typeof a.place!=='string')||
    g.markers.some(m=>!check(m,{x:0,z:0,at:0}))||g.radio.some(m=>!Number.isFinite(m?.when)||!check(m.obs,{x:0,z:0,at:0})))throw Error('État incomplet')
  return g
}
