import * as T from 'three'
import {mergeGeometries} from 'three/addons/utils/BufferGeometryUtils.js'
export const V=(...a)=>new T.Vector3(...a)
export const group=(parent,x=0,y=0,z=0)=>{const a=new T.Group();a.position.set(x,y,z);parent.add(a);return a}
export function random(seed=12){return ()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296)}
const materials=new Map()
export function mat(color){
  if(typeof color==='object')return color
  if(!materials.has(color))materials.set(color,new T.MeshLambertMaterial({color,flatShading:true}))
  return materials.get(color)
}
export function add(parent,geo,color,x=0,y=0,z=0){
  const item=new T.Mesh(geo,mat(color))
  item.position.set(x,y,z)
  parent.add(item)
  return item
}
const cube=new T.BoxGeometry(),sphere=new T.SphereGeometry(1,20,14),stone=new T.IcosahedronGeometry(1,0)
export function shape(parent,geo,c,x,y,z,w,h,d){
  const m=add(parent,geo,c,x,y,z);m.scale.set(w,h,d);return m
}
export const box=(p,...args)=>shape(p,cube,...args)
export const ball=(p,...args)=>shape(p,sphere,...args)
export const rock=(p,...args)=>shape(p,stone,...args)
// Bake rigid, coloured parts together so the number of pines, windows or railings
// has no effect on draw calls. Positions stay local to the moving parent.
export function bake(root){
  const parts=[]
  root.updateWorldMatrix(true,true)
  const inv=root.matrixWorld.clone().invert()
  root.traverse(m=>{
    if(!m.isMesh)return
    const g=m.geometry.index?m.geometry.toNonIndexed():m.geometry.clone()
    g.applyMatrix4(new T.Matrix4().multiplyMatrices(inv,m.matrixWorld))
    for(const k in g.attributes)if(k!=='position'&&k!=='normal')g.deleteAttribute(k)
    const col=m.material.color,colors=new Float32Array(g.attributes.position.count*3)
    for(let i=0;i<colors.length;i+=3)col.toArray(colors,i)
    g.setAttribute('color',new T.BufferAttribute(colors,3));parts.push(g)
  })
  root.clear()
  return add(root,mergeGeometries(parts),new T.MeshLambertMaterial({vertexColors:true,flatShading:true}))
}
function amphibian(color,shine=45){
  return new T.MeshPhongMaterial({color,specular:0x8caa99,shininess:shine})
}
export function monster(scene){
  const root=group(scene),head=group(root)
  const skin=amphibian(0x28504b),light=amphibian(0x6a8365),dark=amphibian(0x142e31),lip=amphibian(0x111f24)
  const skull=ball(head,skin,0,0,0,.57,.53,.78)
  skull.rotation.x=.07
  ball(head,light,0,-.205,-.62,.438,.215,.695)
  ball(head,lip,0,-.127,-.63,.465,.17,.726)
  ball(head,skin,0,-.018,-.63,.49,.254,.735)
  const dots=group(head),rand=random(123)
  const eyes=[]
  for(const a of [-1,1]){
    ball(head,dark,.464*a,.095,-.31,.119,.162,.178)
    const e=group(head,.54*a,.095,-.33);eyes.push(e)
    ball(e,new T.MeshBasicMaterial({color:0xe8a839}),0,0,0,.074,.102,.107)
    ball(e,lip,.059*a,0,-.01,.028,.086,.038)
    ball(e,new T.MeshBasicMaterial({color:0xffffec}),.066*a,.048,-.045,.022,.021,.022)
    ball(head,skin,.42*a,.24,-.31,.151,.117,.31).rotation.x=.18
    ball(head,skin,.232*a,.13,-1.075,.127,.073,.15)
    ball(head,lip,.25*a,.172,-1.115,.074,.047,.085)
    const horn=add(head,new T.ConeGeometry(.115,.47,8),light,.29*a,.465,.235)
    horn.rotation.x=.68;horn.rotation.z=-.26*a
    for(let i=0;i<23;i++){
      const z=rand()*1.04-.62,y=rand()*.16-.16
      const x=.57*Math.sqrt(Math.max(.04,1-(y/.53)**2-(z/.78)**2))
      const q=rand()*.036+.014
      rock(dots,i%3?0x62826c:0x1c3632,x*a,y,z,q,q,q*1.6)
    }
  }
  bake(dots)
  // Smooth variable-radius tube from the back of the skull to the tail.
  const path=[
    [0,2.88,-2.62,.35],[0,2.67,-2.23,.38],[0,2.13,-2.05,.34],[0,1.43,-2,.38],
    [0,.62,-1.8,.46],[0,-.08,-1.45,.63],[0,-.55,-.84,.86],[0,-.68,0,1.03],
    [0,-.53,1.1,1.16],[0,-.49,2.1,1.14],[0,-.58,3.2,.98],[0,-.66,4.27,.68],
    [0,-.65,5.3,.46],[0,-.42,6.42,.335],[0,-.25,7.56,.24],[0,-.44,8.52,.15],[0,-.8,9.78,.015]]
  const points=path.map(()=>V()),curve=new T.CatmullRomCurve3(points,false,'catmullrom')
  const rings=65,sides=24,geo=new T.BufferGeometry(),pos=new Float32Array(rings*sides*3),cols=[],index=[]
  for(let i=0;i<rings;i++)for(let j=0;j<sides;j++){
    const a=2*Math.PI*j/sides
    const c=new T.Color(Math.sin(a)<-.54?0x91a178:Math.sin(a)>.45?0x1b3c3b:0x315e53)
    if(rand()>.74)c.lerp(new T.Color(0x708e70),.28)
    cols.push(...c.toArray())
    const n=i*sides+j,m=i*sides+(j+1)%sides
    if(i<rings-1)index.push(n,m,n+sides,m,m+sides,n+sides)
  }
  geo.setAttribute('position',new T.BufferAttribute(pos,3).setUsage(T.DynamicDrawUsage))
  geo.setAttribute('color',new T.Float32BufferAttribute(cols,3))
  geo.setIndex(index)
  const body=add(root,geo,new T.MeshPhongMaterial({vertexColors:true,side:T.DoubleSide,specular:0x628b84,shininess:27}))
  body.frustumCulled=false
  const crest=new T.InstancedMesh(new T.ConeGeometry(1,1,6),light,24)
  const scalePart=new T.Object3D(),axisY=V(0,1,0)
  crest.frustumCulled=false
  root.add(crest)
  const fins=[]
  for(const a of [-1,1])for(const z of [.2,3.3]){
    const f=group(root,a*.69,-.8,z)
    ball(f,skin,.94*a,0,.67,1.54,.145,.49).rotation.y=-a*.62
    ball(f,light,1.36*a,.008,1.12,.99,.127,.31).rotation.y=-a*.62
    fins.push({f,a,z})
  }
  const along=V(),across=V(),up=V(),center=V(),xx=V(1,0,0)
  function swim(t,speed,dive,turn,whip){
    const cycle=t*1.55+speed*.04
    for(let i=0;i<path.length;i++){
      const [x,y,z]=path[i],amp=Math.max(0,i-8)/8,n=Math.max(0,1-i/6)
      const phase=t*1.6-i*.65
      points[i].set(x+amp*(1.32*Math.sin(phase)+turn*2.7+whip*2.6)+n*(.095*Math.sin(cycle*.54)+turn*.63),
        y+.055*Math.sin(cycle-i*.51)+amp*amp*.21*Math.sin(phase)+n*(-2.6*dive),
        z-n*2.5*dive)
    }
    head.position.copy(points[0])
    head.rotation.set(.045*Math.sin(cycle)-dive*.12,-turn*.4+.115*Math.sin(t*.72),.04*Math.sin(t*.95))
    for(const e of eyes)e.scale.y=1-.94*Math.pow(Math.max(Math.sin(t*1.09),0),190)
    for(let i=0;i<rings;i++){
      const u=i/(rings-1),k=Math.min(path.length-2,Math.floor(i/4))
      const radius=T.MathUtils.lerp(path[k][3],path[k+1][3],i/4-k)
      curve.getPoint(u,center);curve.getTangent(u,along)
      up.crossVectors(along,xx).normalize();across.crossVectors(up,along)
      for(let j=0;j<sides;j++){
        const a=2*Math.PI*j/sides,r=radius*Math.cos(a),q=radius*Math.sin(a),o=(i*sides+j)*3
        pos[o]=center.x+r*across.x+q*up.x
        pos[o+1]=center.y+r*across.y+q*up.y
        pos[o+2]=center.z+r*across.z+q*up.z
      }
      if(i%2===0&&i>0&&i<=48){
        const m=scalePart,s=.072+radius*.12
        m.position.copy(center).addScaledVector(up,radius*.98)
        m.quaternion.setFromUnitVectors(axisY,up)
        m.rotateX(.48);m.scale.set(s*.52,s*1.72,s*1.26)
        m.updateMatrix();crest.setMatrixAt(i/2-1,m.matrix)
      }
    }
    crest.instanceMatrix.needsUpdate=true
    geo.attributes.position.needsUpdate=true
    geo.computeVertexNormals()
    for(const {f,a,z} of fins){
      f.rotation.z=a*(.44*Math.sin(cycle*1.6-z*.41)-.28)+turn*.35
      f.rotation.y=a*.27*Math.cos(cycle*1.6-z*.41)
    }
  }
  return {root,swim,head}
}

export function vessel(scene,role){
  const root=group(scene),hull=group(root)
  const color=[0xb54727,0xd7b878,0x356777,0x8f3930][role]
  const timber=0x663827,white=0xe6d7b0,ink=0x18272c
  const g=new T.CylinderGeometry(1.0,.62,1.04,12,1,false)
  shape(hull,g,color,0,.22,0,1.41,1,3.52)
  shape(hull,g,white,0,.53,0,1.41,.2,3.5)
  shape(hull,g,timber,0,.72,0,1.44,.125,3.54)
  shape(hull,g,0x392c22,0,.79,0,1.23,.02,3.19)
  for(const z of [-1.4,.15,1.35])box(hull,0x995333,0,.862,z,2.22,.13,.48)
  box(hull,ink,0,.68,3.19,.67,.95,.6)
  box(hull,0xd02b14,.83,1.13,.19,.175,.44,.175)
  box(hull,white,.83,1.36,.19,.175,.07,.175)
  box(hull,0x423626,-.81,1.87,1.4,.057,3.4,.057)
  box(hull,0xe76424,-.81,3.25,1.78,.056,.44,.76)
  if(role>=2){
    box(hull,white,0,1.13,1.32,2.18,.74,2)
    box(hull,0x265054,0,1.89,1.32,1.96,.81,1.88)
    box(hull,white,0,2.35,1.32,2.4,.17,2.18)
    box(hull,ink,0,3.15,1.32,.081,1.53,.081)
    for(const x of [-1,0,1])box(hull,white,x,1.85,.34,.1,.9,.13)
  }
  bake(hull)
  const people=[]
  for(const side of [-1,1]){
    const actor=group(root,side*.54,.87,side-.46)
    if(side===1&&role>=2)actor.position.z=-.13
    const coat=side>0?0xefaa25:0x46534c
    rock(actor,coat,0,.45,0,.398,.66,.314)
    rock(actor,0xd59265,0,1.15,0,.213,.254,.215)
    rock(actor,side===1?0xc84324:ink,0,1.32,.048,.253,.207,.265)
    box(actor,ink,0,1.12,-.33,.4,.19,.14)
    for(const a of [-1,1])box(actor,coat,a*.27,.79,-.205,.184,.61,.189).rotation.x=-.58
    bake(actor)
    actor.scale.setScalar(side===1?.79:1)
    people.push(actor)
  }
  const flash=ball(root,new T.MeshBasicMaterial({color:0xfff6cf}),.54,1.79,-.36,.3,.3,.3)
  flash.visible=false
  return {root,people,flash}
}
