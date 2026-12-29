// Dawn palette: slate, peat, amber rim light and the orange paint of a working boat.
import * as T from 'three'
import {V,group,add,box,ball,bake,monster,vessel} from './models.js'
import {landscape} from './landscape.js'
import {water} from './water.js'
import {mix,clamp,distance,objective,barriers,shore,bed} from './lake.js'

export function makeView(canvas){
  const renderer=new T.WebGLRenderer({canvas,antialias:true,alpha:false,powerPreference:'high-performance'})
  const scene=new T.Scene(),camera=new T.PerspectiveCamera(54,1,.09,1400)
  camera.rotation.order='YXZ'
  const fog=new T.FogExp2(0xe4c49d,.0045)
  scene.fog=fog
  const ambient=new T.HemisphereLight(0xffefd5,0x679594,1.66)
  const key=new T.DirectionalLight(0xffcc88,2.25)
  key.position.set(-5,7,-4)
  scene.add(ambient,key)
  const advance=landscape(scene),lake=water(scene)
  const ness=monster(scene)
  const fleet=[0,1,2,3,3,1,2,2,2].map(role=>vessel(scene,role))
  const buoy=group(scene)
  ball(buoy,0xe56016,0,.2,0,.48,.54,.48)
  box(buoy,0x553826,0,1,0,.074,2.15,.074)
  box(buoy,0xffb521,.35,1.88,0,.86,.54,.09)
  bake(buoy)
  const rings=Array.from({length:15},()=>{
    const r=add(scene,new T.RingGeometry(.963,1,52),new T.MeshBasicMaterial({color:0xc2eded,side:T.DoubleSide,transparent:true,depthWrite:false}))
    r.rotation.x=-Math.PI/2;return r
  })
  let sub=false,quality=1,clock=0,phase=0,eased=0,frame=0
  function resize(scale=quality){
    quality=scale
    const w=innerWidth,h=innerHeight
    camera.aspect=w/h
    renderer.setPixelRatio(Math.min(1.7,devicePixelRatio,Math.sqrt(1500000/(w*h)))*scale)
    renderer.setSize(w,h,false);camera.updateProjectionMatrix()
  }
  resize()
  const focus=V(),loc=V(),point=V()
  const golden=new T.Color(0xe9c9a8),grey=new T.Color(0x9eb7b6),peat=new T.Color(0x17484a)
  function draw(g,title,dt,look,turn,flat=false){
    clock+=dt;frame++
    const {p}=g,ratio=camera.aspect,t=title?clock:g.t,small=ratio<1
    const fov=title?(small?61:42):62
    if(camera.fov!==fov){camera.fov=fov;camera.updateProjectionMatrix()}
    const u=lake.uniforms
    u.clock.value=t
    u.storm.value=!title&&g.stage===5?.86:0
    u.dusk.value=title?0:[0,.16,.9,.13,.21,.6,.35,.3,.04,.05][g.stage]
    const y=title?0:p.depth
    phase+=dt*(1.3+(title?.24:Math.abs(p.speed)*.43))
    const bob=Math.sin(t*1.05)*.058
    if(title){
      camera.position.set(0,1.35,59)
      camera.rotation.set(small?-.033:.024,0,0,'YXZ')
      ness.root.position.set(small?2.45:2.55+1.22*ratio,small?1.02+bob:bob,small?49.5:51)
      ness.root.rotation.y=1.24+.055*Math.sin(t*.38)
      ness.swim(phase,0,0,0,0)
      eased=0
    }else{
      const dip=clamp(y/1.6,0,1),height=-Math.min(1,y/.85)*2.98-Math.max(0,y-.85)+dip*2.6
      ness.root.position.set(p.x,height+bob,p.z)
      ness.root.rotation.y=-p.yaw
      eased=mix(eased,turn,1-Math.exp(-dt*3.4))
      ness.swim(phase,p.speed,dip,eased,Math.sin(Math.max(0,g.cool-3.25)*4.19))
      const yaw=p.yaw+look.x,stretch=(small?11.7:10.4)+Math.abs(p.speed)*.12
      const eyeY=y>.92?Math.min(-.24,-.35-(y-.92)*.76+look.y*4):Math.max(.21,(4.2+look.y*4.8)*(1-y/.92))
      const aimY=y>.92?-y+.19:1.04-y*1.41
      let length=stretch
      for(let d=1.6;d<stretch;d+=.65){
        const x=p.x-Math.sin(yaw)*d,z=p.z+Math.cos(yaw)*d
        if(barriers.some(([u,v,r])=>Math.hypot(u-x,v-z)<r+1)||Math.abs(x)>shore(z)-1||z>93||z< -547||bed(x,z)>eyeY-.75){
          length=Math.max(1.5,d-.76);break
        }
      }
      loc.set(p.x-Math.sin(yaw)*length,eyeY,p.z+Math.cos(yaw)*length)
      loc.y=Math.max(loc.y,bed(loc.x,loc.z)+.6)
      focus.set(p.x+Math.sin(yaw)*4,aimY,p.z-Math.cos(yaw)*4)
      camera.position.copy(loc);camera.lookAt(focus)
    }
    sub=!title&&camera.position.y<0
    u.depth.value=y;u.creature.value.copy(ness.root.position)
    const wave=g.markers.findLast(m=>m.type==='vague')
    if(wave)u.wave.value.set(wave.x,wave.z,t-wave.at)
    else u.wave.value.z=-1
    fog.color.copy(sub?peat:golden)
    if(!sub)fog.color.lerp(grey,u.storm.value)
    fog.density=sub?.045:title?.0054:.0049+u.storm.value*.005
    key.intensity=sub?1.14:2.28
    ambient.intensity=sub?2.55:1.73
    scene.background=fog.color
    lake.sky.visible=!sub
    advance(t,title?{x:0,z:49,depth:0}:p,sub,u.storm.value>.3)
    for(const r of rings)r.visible=false
    let used=0
    function ripple(x,z,radius,opacity,col=0xffe6bc,h=.028){
      if(used===rings.length)return
      const r=rings[used++];r.visible=true
      r.position.set(x,h,z);r.scale.setScalar(radius)
      r.material.opacity=opacity;r.material.color.setHex(col)
    }
    for(let i=0;i<fleet.length;i++){
      const {root,people,flash}=fleet[i],b=g.boats[i]
      root.visible=title?i===0:distance(b,p)<226
      if(!root.visible)continue
      root.position.set(title?(small?-3.8:1.69):b.x,Math.sin(t*1.23+i)*.086,title?29:b.z)
      root.rotation.set(.022*Math.sin(t),title?1.4:-b.heading,.035*Math.cos(t*1.2+i),'YXZ')
      for(const actor of people)actor.rotation.y=b.heading-b.focus
      flash.visible=!title&&b.shutter>.28
      if(!title&&b.role===2&&b.ping<3.6&&distance(b,p)<65){
        ripple(b.x,b.z,(3.7-b.ping)*11,.56,0xffb54a,sub?-p.depth:.07)
      }
    }
    if(!title)for(const m of g.markers){
      const age=t-m.at
      ripple(m.x,m.z,1+age*1.54,(1-age/6)*.32)
    }
    if(!sub&&y<1.1){
      for(let j=0;j<3;j++){
        const a=(t*.34+j/3)%1
        ripple(ness.root.position.x-1.6*Math.sin(ness.root.rotation.y),ness.root.position.z-1.6*Math.cos(ness.root.rotation.y),.52+a*2.23,(1-a)*.45)
      }
    }
    const target=objective(g)
    buoy.visible=!!target&&!title
    if(buoy.visible)buoy.position.set(target.x,bob,target.z)
    lake.reflect(renderer,camera,sub,flat)
    renderer.render(scene,camera)
    if(!target||title)return null
    point.set(target.x,2.98,target.z).project(camera)
    return {x:point.x,y:point.y,inFront:point.z<1,sub}
  }
  // The press camera renders once per new album entry. Never read the main
  // framebuffer or allocate a high-resolution texture during ordinary play.
  const film=new T.WebGLRenderTarget(280,158)
  film.texture.colorSpace=T.SRGBColorSpace
  const lens=new T.PerspectiveCamera(42,280/158,.18,850)
  lens.rotation.order='YXZ'
  const print=document.createElement('canvas')
  print.width=280;print.height=158
  const paper=print.getContext('2d')
  const filmData=paper.createImageData(280,158), pixels=new Uint8Array(280*158*4)
  function photograph(id){
    const b=fleet[id].root
    lens.position.copy(b.position);lens.position.y=2.15
    ness.head.getWorldPosition(point)
    point.y-=.53
    lens.fov=clamp(550/Math.max(1,lens.position.distanceTo(point)),24,83)
    lens.updateProjectionMatrix();lens.lookAt(point)
    const hide=buoy.visible
    b.visible=false;buoy.visible=false
    lake.reflect(renderer,lens,false,false)
    renderer.setRenderTarget(film)
    renderer.render(scene,lens)
    renderer.readRenderTargetPixels(film,0,0,280,158,pixels)
    renderer.setRenderTarget(null)
    for(let i=0;i<158;i++){
      const row=(157-i)*1120
      filmData.data.set(pixels.subarray(row,row+1120),i*1120)
    }
    paper.putImageData(filmData,0,0)
    b.visible=true;buoy.visible=hide
    return print.toDataURL('image/jpeg',.76)
  }
  return {resize,draw,photograph,renderer}
}
