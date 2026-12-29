import test from 'node:test'
import assert from 'node:assert/strict'
import {start,restore,step,ending,objective,crew,hear,perceive,pilot,wrap,distance,blocked,clamp} from '../src/lake.js'
const events=()=>{}
function run(g,seconds,move={}){
  for(let i=0;i<Math.round(seconds*60);i++)step(g,{turn:0,forward:0,dive:0,...move},1/60,events)
}
test('Dores laisse le temps de choisir puis le profil net d’Isla reste dans l’album',()=>{
  const g=start()
  run(g,3)
  assert.equal(g.album.length,0)
  run(g,5)
  assert.equal(g.album[0].role,0)
  assert.ok(g.album[0].sharp)
  assert.deepEqual(restore(JSON.parse(JSON.stringify({g,v:1}))).album,g.album)
  run(g,24)
  assert.equal(g.album.length,1)
  assert.ok(g.badges.includes('star'))
})
test('Fantôme traverse sous la barque et remonte derrière le rocher',()=>{
  const g=start()
  run(g,1,{forward:1,dive:1})
  run(g,3,{forward:1})
  assert.ok(g.badges.includes('ghost'))
  assert.equal(g.album.length,0)
  Object.assign(g.p,{x:-25,z:18,speed:0})
  assert.ok(blocked(g.boats[0],g.p))
  run(g,5,{dive:-1})
  assert.equal(g.album.length,0)
})
test('Farceur laisse la vedette à la vague puis se retire',()=>{
  const g=start()
  run(g,.05,{splash:true,dive:1})
  run(g,3,{forward:1,dive:1})
  assert.ok(g.badges.includes('trick'))
  assert.equal(g.album.length,0)
})
test('Les indices expirent et ne poursuivent pas le joueur invisible',()=>{
  const b=crew([0,5,0],0)
  const obs={x:22,z:5,at:0,type:'sillage',weight:.5}
  hear(b,obs,0)
  obs.x=-40
  for(let i=0;i<60;i++)pilot(b,i/10,.1)
  assert.equal(b.target.x,22)
  assert.ok(b.x>0)
  assert.equal(perceive(b,{x:b.x-12,z:5,depth:5},6),null)
  hear(b,{...obs,at:6,type:'radio'},8.6)
  assert.equal(b.target.x,-40)
  pilot(b,20,.1)
  assert.equal(b.target,null)
})
test('La radio conserve une observation datée et retardée',()=>{
  const g=start()
  g.boats[1]=crew([-19,49,1],1)
  g.boats[1].focus=-Math.PI*.5
  g.boats[0].focus=Math.PI
  run(g,.1)
  const x=g.p.x
  g.p.x=20;g.p.depth=6
  run(g,1.8)
  assert.equal(g.boats[1].target,null)
  run(g,.9)
  assert.equal(g.boats[1].target.x,x)
  assert.equal(g.boats[1].target.type,'radio')
})
test('La remontée assistée évite la panne d’air',()=>{
  const g=start()
  Object.assign(g.p,{air:.09,depth:12})
  run(g,5,{dive:1})
  assert.ok(g.p.air>.94&&!g.rising)
})
test('Trois épilogues, priorité à la preuve publique antérieure',()=>{
  assert.equal(ending([]),0)
  assert.equal(ending([],true),1)
  assert.equal(ending([{role:0,sharp:true}]),1)
  assert.equal(ending([{role:3,sharp:true}],false),2)
  assert.equal(ending([],true,1),2)
  assert.equal(ending([{role:3,sharp:false}],false),0)
})
test('Refuse une sauvegarde incomplète ou corrompue',()=>{
  for(const sample of [null,{}, {v:1,g:{stage:3}}, {v:1,g:{...start(),p:{}}},{v:1,g:{...start(),boats:[{}]}}])
    assert.throws(()=>restore(sample))
})
test('Parcourt les neuf séquences en nageant sans se faire photographier',()=>{
  const g=start()
  const route=[
    [],[{x:-24,z:-89}], [{x:-24,z:-89},{x:0,z:13}], [{x:0,z:12},{x:0,z:-65}],
    [{x:-13,z:-342}], [{x:0,z:-316},{x:56,z:-274}],
    [{x:12,z:-313}],[],[{x:-3,z:-53},{x:0,z:9}]
  ]
  for(let i=0;i<9;i++){
    const target=objective(g)
    const points=[...route[i],target]
    for(const to of points){
      let n=0
      while((to===target?g.stage===i:distance(g.p,to)>4)&&n++<10000){
        const p=g.p,d=distance(p,to),a=wrap(Math.atan2(to.x-p.x,p.z-to.z)-p.yaw)
        const deep=p.depth>6
        const move={turn:clamp(a*3,-1,1),forward:Math.abs(a)<.43&&d>3?(d<16?.4:1):0,dive:deep?0:1,splash:i===4&&d<10}
        step(g,move,1/30,events,true)
      }
      assert.ok(n<10000,'Étape '+i+' bloquée à '+g.p.x+', '+g.p.z)
    }
  }
  assert.equal(g.ending,0)
  assert.equal(g.album.length,0)
  assert.equal(objective(g),undefined)
  run(g,1,{turn:1})
  assert.ok(g.stage===9&&Number.isFinite(g.p.yaw))
})
