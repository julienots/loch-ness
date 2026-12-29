import * as T from 'three'
import {shore,rocks,bed} from './lake.js'
import {group,box,rock,bake,add,V,random} from './models.js'

function terrain(parent,cols,rows,point){
  const pos=[],idx=[],colors=[]
  for(let i=0;i<=rows;i++)for(let j=0;j<=cols;j++){
    const [x,y,z,c]=point(j,i)
    pos.push(x,y,z);colors.push(...new T.Color(c).toArray())
    const a=pos.length/3-1,w=cols+1
    if(i>0&&j>0)idx.push(a-w-1,a-1,a,a-w-1,a,a-w)
  }
  const geo=new T.BufferGeometry()
  geo.setAttribute('position',new T.Float32BufferAttribute(pos,3))
  geo.setAttribute('color',new T.Float32BufferAttribute(colors,3));geo.setIndex(idx);geo.computeVertexNormals()
  return add(parent,geo,new T.MeshLambertMaterial({vertexColors:true,side:T.DoubleSide,flatShading:true}))
}
function castle(parent,x,z){
  const site=group(parent,x,0,z)
  rock(site,0x434842,0,-1.3,1,18,6.1,14)
  rock(site,0x53643b,-3,1,1,14,4,10)
  const stone=0x5c5145
  for(const [u,v,w,h] of [[0,0,5,11],[-8,.4,3.8,6],[4,2,2,7]]){
    box(site,stone,u,3+h/2,v,w,h,w*.85)
    for(let i=0;i<4;i++){
      if(i!==1||u===0)box(site,stone,u-w*.38+i*w*.25,h+3,v+w*.31,w*.14,1.57,1.03)
      if(i!==2)box(site,stone,u+w*.36,h+3,v-w*.34+i*w*.23,1,.6+i*.54,1)
    }
    for(let i=0;i<3;i++)for(const a of [-1,1]){
      box(site,0x171f20,u+a*w*.244,h+1.35-i*2.7,v+w*.43,.56,1.36,.1)
      box(site,0x171f20,u-w*.51,h+1.35-i*2.7,v+a*w*.24,.1,1.36,.56)
    }
  }
  box(site,stone,-4.5,4.2,0,8,4,3)
  box(site,0x1e2524,-2,15.4,1,.11,4.3,.11)
  box(site,0xc26c33,-.77,17,1,2.55,1,.15).rotation.z=.085
  bake(site)
}
export function landscape(scene){
  const world=group(scene),rand=random()
  // Ridgelines run down both sides, with three increasingly pale folds at either end.
  for(const side of [-1,1]){
    for(let l=0;l<3;l++){
      terrain(world,7,130,(j,i)=>{
        const z=225-i*7.1, h=17+15*l+(14+10*l)*(.5+.5*Math.sin(i*.32+l+side))+Math.sin(i*.72)*5+rand()*4
        const rise=j/7
        const x=side*(shore(z)+l*63+rise*(60+l*16))
        return [x,-1+h*rise,z,[0x485746,0x59645f,0x656467][l]]
      })
    }
    for(let section=0;section<7;section++){
      const groupTrees=group(world)
      for(let j=0;j<90;j++){
        const z=108-section*93-rand()*93,offset=rand()*11, h=3+rand()*8
        const x=side*(shore(z)+offset)
        const c=rand()>.45?0x1c3632:0x344734
        const y=offset*.38-1.6
        add(groupTrees,new T.ConeGeometry(h*.22,h,5),c,x,y+h*.5,z)
        if(j%2) add(groupTrees,new T.ConeGeometry(h*.18,h*.75,5),c,x,y+h*.83,z)
        if(j%5===1)rock(groupTrees,0x383c37,x-side*offset,y-2,z,4,4,5)
      }
      bake(groupTrees)
    }
    for(let l=0;l<3;l++){
      const heights=Array.from({length:105},(_,i)=>
        (23+42*l)*(1+.39*Math.cos(.18*i+l*4)+.13*Math.sin(.53*i+side)+.1*rand())*Math.min(1,.51+Math.abs(i-51)*.035))
      terrain(world,104,4,(i,j)=>[(i-52)*(5+l*3),-3+heights[i]*j/4,
        (side<0?-556:101)+side*(l*74+j*9),[0x475847,0x475459,0x716260][l]])
    }
  }
  // An uninhabited promontory at the bend behind Dores.
  const spur=group(world)
  for(let i=0;i<75;i++){
    const x=55+i*.92,z=-63+rand()*9
    rock(spur,0x37423b,x,0,z,6,6+rand()*3,12)
    add(spur,new T.ConeGeometry(1.5,5+rand()*8,6),0x293f36,x,7+rand()*3,z)
  }
  bake(spur)
  castle(world,49,-55);castle(world,-82,-107)
  terrain(world,52,145,(i,j)=>{
    const x=(i-26)*4.7,z=105-j*4.6
    return [x,bed(x,z)-.35+rand()*.5,z,rand()<.26?0x4c6650:0x486254]
  })
  const ridges=group(world)
  for(const [x,z,r] of rocks){
    rock(ridges,0x4d5650,x,-r*.55,z,r*1.05,r*1.29,r*1.14).rotation.y=x
    rock(ridges,0x434b41,x,-12,z,r*1.13,18,r*.98)
    rock(ridges,0x717047,x-.3,r*.48,z,r*.49,r*.28,r*.52)
    for(let i=0;i<5;i++)add(ridges,new T.ConeGeometry(1.16,4+rand()*5,6),0x1d3731,x+rand()*5-2,r*.59+1,z+rand()*2-1)
  }
  bake(ridges)
  const village=group(world)
  for(const [x,z] of [[36,78],[-77,-491],[83,-239],[-90,-343],[-53,85]]){
    const y=1.4
    box(village,0x544235,x,y-.3,z,3,.48,33)
    for(let j=-15;j<=16;j+=4)for(const a of [-1,1])box(village,0x3c3028,x+1.52*a,-2,z+j,.28,8.4,.28)
    for(let i=-1;i<2;i++){
      const u=x+i*6.38
      box(village,0xb19872,u,y+1.44,z+9,5.9,3.28,5.4)
      for(const a of [-1,1]){
        box(village,0x463d37,u+a*1.6,y+3.68,z+9,3.87,.35,6.2).rotation.z=-a*.46
        box(village,0xfabb5e,u+a*1.5,y+1.65,z+6.27,1.12,1.3,.15)
      }
      box(village,0x6a4330,u-1.8,y+4.3,z+9,.69,2,.75)
    }
  }
  bake(village)
  const silt=group(world)
  for(let i=0;i<400;i++){
    const x=rand()*158-79,z=89-rand()*614,r=rand()*2+.26
    rock(silt,0x40685d,x,bed(x,z)-.7,z,r*1.45,r,r*1.8)
    if(i%3===0)for(let k=0;k<4;k++){
      const h=1.4+rand()*3.2
      add(silt,new T.ConeGeometry(.22,h,4),0x608651,x+rand(),bed(x,z)+h*.38,z+rand()).rotation.z=rand()*.65
    }
  }
  bake(silt)
  const birds=group(scene)
  for(let i=0;i<12;i++){
    const x=rand()*50-24,y=rand()*7+7,z=rand()*14-8
    for(const a of [-1,1])rock(birds,0x252731,x+a*.42,y,z,.58,.087,.17).rotation.z=a*.37
  }
  bake(birds)
  const fish=group(scene)
  for(let i=0;i<26;i++){
    const x=rand()*8,y=rand()*2,z=rand()*6
    rock(fish,0xadc2aa,x,y,z,.31,.11,.08)
    rock(fish,0x839d91,x-.28,y,z,.1,.132,.047)
  }
  bake(fish)
  const motes=new Float32Array(770*3)
  for(let i=0;i<motes.length;i++)motes[i]=(rand()-.5)*36
  const dust=new T.BufferGeometry()
  dust.setAttribute('position',new T.BufferAttribute(motes,3))
  const specks=new T.Points(dust,new T.PointsMaterial({color:0xbeddcf,size:.038,transparent:true,opacity:.48}))
  scene.add(specks)
  const streaks=new Float32Array(2*450*3)
  for(let k=0;k<streaks.length;k+=6){
    const x=(rand()-.5)*40,z=(rand()-.5)*40,y=rand()*22
    streaks.set([x,y,z,x-.095,y+.59,z],k)
  }
  const rainGeo=new T.BufferGeometry()
  rainGeo.setAttribute('position',new T.BufferAttribute(streaks,3))
  const rain=new T.LineSegments(rainGeo,new T.LineBasicMaterial({color:0xc2dce0,opacity:.35,transparent:true,depthWrite:false}))
  scene.add(rain)
  const log=group(scene,-57,.18,-353)
  rock(log,0x603e2a,0,0,0,3.8,.47,.45)
  rock(log,0x694e32,-1.7,.7,.14,.28,1.34,.32).rotation.z=.39
  bake(log)
  return function(t,p,under,raining){
    log.position.y=.2+Math.sin(t*1.53)*.09
    log.rotation.z=.039*Math.sin(t)
    rain.visible=raining&&!under
    if(rain.visible){
      rain.position.set(p.x,0,p.z)
      for(let k=1;k<streaks.length;k+=6){
        const y=(22+(k*.153-t*15)%22)%22
        streaks[k]=y;streaks[k+3]=y+.59
      }
      rainGeo.attributes.position.needsUpdate=true
    }
    birds.position.set(Math.sin(t*.075)*27,Math.sin(t*.51),p.z-66)
    birds.visible=!under
    fish.visible=under
    fish.position.set(p.x-5+Math.sin(t*.34)*11,-7+Math.sin(t),p.z-10)
    specks.visible=under
    specks.position.set(p.x,Math.sin(t*.54)-p.depth,p.z)
  }
}
