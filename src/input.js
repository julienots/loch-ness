import {clamp} from './lake.js'
export function controls(hud,active,onBack){
  const buttons=new Map(),keys=new Set(),look={x:0,y:0}
  let left=null,right=null,h=0,v=0,wave=false,dragUntil=0
  const pad=document.getElementById('joystick'),stick=document.getElementById('stick')
  function steer(e){
    const x=(e.clientX-left.x)/left.r,y=(e.clientY-left.y)/left.r
    const k=1/Math.max(1,Math.hypot(x,y))
    h=x*k;v=-y*k
    stick.style.transform='translate('+h*left.r+'px,'+(-v*left.r)+'px)'
  }
  function reset(){
    left=right=null;h=v=0;wave=false;keys.clear();buttons.clear()
    look.x=look.y=0
    stick.style.transform=''
    for(const b of hud.querySelectorAll('.pressed'))b.classList.remove('pressed')
  }
  hud.addEventListener('pointerdown',e=>{
    if(!active())return
    const b=e.target.closest('button')
    if(b&&!b.dataset.move)return
    e.preventDefault()
    hud.setPointerCapture(e.pointerId)
    if(b){
      buttons.set(e.pointerId,b);b.classList.add('pressed')
      if(b.dataset.move==='splash')wave=true
    }else if(e.clientX<innerWidth*.46&&!left){
      const r=pad.getBoundingClientRect()
      const inside=pad.contains(e.target)
      left={id:e.pointerId,x:inside?r.left+r.width/2:e.clientX,y:inside?r.top+r.height/2:e.clientY,r:r.width*.35}
      steer(e)
    }else if(!right)right={id:e.pointerId,x:e.clientX,y:e.clientY}
  })
  hud.addEventListener('pointermove',e=>{
    if(left?.id===e.pointerId)steer(e)
    if(right?.id===e.pointerId){
      look.x-=(e.clientX-right.x)*.008
      look.y=clamp(look.y+(e.clientY-right.y)*.006,-.61,1)
      right.x=e.clientX;right.y=e.clientY
    }
  })
  function up(e){
    if(left?.id===e.pointerId){left=null;v=h=0;stick.style.transform=''}
    if(right?.id===e.pointerId){right=null;dragUntil=performance.now()+800}
    buttons.get(e.pointerId)?.classList.remove('pressed')
    buttons.delete(e.pointerId)
  }
  for(const name of ['pointerup','pointercancel','lostpointercapture'])hud.addEventListener(name,up)
  window.addEventListener('keydown',e=>{
    if(e.code==='Escape'&&!e.repeat){onBack();return}
    if(!active())return
    if(e.code==='Space'){e.preventDefault();if(!e.repeat)wave=true}
    keys.add(e.key.toLowerCase())
  })
  window.addEventListener('keyup',e=>keys.delete(e.key.toLowerCase()))
  function read(dt){
    if(!right&&performance.now()>dragUntil){
      look.x*=Math.exp(-dt*3.1);look.y*=Math.exp(-dt*3.1)
    }
    const moves=new Set([...buttons.values()].map(b=>b.dataset.move))
    const key=(...codes)=>Number(codes.some(code=>keys.has(code)))
    const action={
      turn:clamp(h+key('arrowright','d')-key('arrowleft','q','a'),-1,1),
      forward:clamp(v+key('arrowup','z','w')-key('arrowdown','s'),-1,1),
      dive:Number(moves.has('dive')||key('c','f'))-Number(moves.has('rise')||key('e','r')),
      dash:moves.has('dash')||keys.has('shift'),splash:wave
    }
    wave=false
    return action
  }
  return {read,reset,look}
}
