// All audio generated offline. Two filtered surf bands, a motor and a slow minor motif.
export function soundscape(){
  let ctx,bus,filter,motor,score,muted=false,bar=-1
  function note(hz,duration,gain=.1,end=hz,delay=0,kind='sine'){
    if(!ctx||muted)return
    const time=ctx.currentTime+delay,osc=ctx.createOscillator(),v=ctx.createGain()
    osc.type=kind
    osc.frequency.setValueAtTime(hz,time)
    osc.frequency.exponentialRampToValueAtTime(end,time+duration)
    v.gain.setValueAtTime(.0001,time)
    v.gain.exponentialRampToValueAtTime(gain,time+Math.min(.045,duration/3))
    v.gain.exponentialRampToValueAtTime(.0001,time+duration)
    osc.connect(v).connect(bus)
    osc.start(time);osc.stop(time+duration+.01)
  }
  function begin(){
    if(muted||!window.AudioContext)return
    if(ctx){ctx.resume().catch(()=>{});return}
    ctx=new AudioContext()
    bus=ctx.createGain();bus.gain.value=.5;bus.connect(ctx.destination)
    const source=ctx.createBufferSource(),data=ctx.createBuffer(1,ctx.sampleRate*4,ctx.sampleRate)
    const a=data.getChannelData(0)
    for(let i=0;i<a.length;i++)a[i]=(Math.random()*2-1)*.36
    source.buffer=data;source.loop=true;filter=ctx.createBiquadFilter();filter.type='lowpass'
    source.connect(filter).connect(bus);source.start()
    const drone=ctx.createOscillator()
    drone.frequency.value=64;drone.type='triangle';motor=ctx.createGain();motor.gain.value=0
    drone.connect(motor).connect(bus);drone.start()
    score=true
  }
  function update(t,depth,threat){
    if(!ctx||muted||ctx.state!=='running')return
    const now=ctx.currentTime
    filter.frequency.setTargetAtTime(depth>1.3?134:620+Math.sin(t*1.6)*230,now,.28)
    motor.gain.setTargetAtTime(threat*.125,now,.34)
    if(score&&bar!==Math.floor(t/3)){
      bar=Math.floor(t/3)
      const root=[110,130.81,164.81,146.83,110,98,130.81,82.4][bar%8]
      note(root,3.8,.112,root*.998)
      note(root*2,3.2,.045,root*2,.72)
      if(bar%2===0)note(root*3,2,.027,root*3,1.42)
    }
  }
  const cue=event=>{
    if(event==='ping'||event==='sonar'){note(855,1.3,.16,773);note(805,.72,.067,722,.23)}
    if(event==='wave'){note(194,.68,.26,35);note(135,.56,.14,53,.075,'triangle')}
    if(event==='photo'){note(724,.082,.14,115,0,'triangle');note(580,.059,.11,97,.13,'square')}
    if(event==='spot')note(216,.46,.13,372)
    if(['award','finish','next'].includes(event)) [293.66,440,523.25].forEach((v,i)=>note(v,1.6,.15,v,i*.16))
  }
  return {begin,update,cue,pause:()=>ctx?.suspend().catch(()=>{}),mute:value=>{muted=value;if(value)ctx?.suspend();else begin()},music:value=>{score=value}}
}
