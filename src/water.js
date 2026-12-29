// Dawn over the loch. Procedural sky, mirrored shore and surface share the same sun.
import * as T from 'three'
import {add,V,random} from './models.js'

function grain(){
  const data=new Uint8Array(256*256),rand=random(724)
  for(let i=0;i<data.length;i++)data[i]=rand()*255
  const tex=new T.DataTexture(data,256,256,T.RedFormat)
  tex.wrapS=tex.wrapT=T.RepeatWrapping
  tex.minFilter=T.LinearMipMapLinearFilter
  tex.magFilter=T.LinearFilter
  tex.generateMipmaps=true;tex.needsUpdate=true
  return tex
}
const base=`
uniform float clock;
uniform float storm;
uniform float dusk;
uniform vec3 sun;
uniform sampler2D grain;
varying vec3 world;
float n(vec2 v){return texture2D(grain,v/256.).r;}
float noise(vec2 p){return n(p)*.54+n(p*2.15)*.27+n(p*4.32)*.13+n(p*8.15)*.06;}
float glitter(vec3 d){return max(0.,dot(d,sun));}
`
export function water(scene){
  const target=new T.WebGLRenderTarget(768,432,{depthBuffer:true})
  const shared={clock:{value:0},storm:{value:0},dusk:{value:0},sun:{value:V(.08,.127,-1).normalize()},grain:{value:grain()}}
  const sky=add(scene,new T.SphereGeometry(1100,36,22),new T.ShaderMaterial({
    uniforms:shared,side:T.BackSide,depthWrite:false,
    vertexShader:`varying vec3 world;
      void main(){world=position;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}`,
    fragmentShader:base+`
    void main(){
      vec3 d=normalize(world);
      float s=glitter(d),h=max(0.,d.y);
      vec3 top=mix(vec3(.048,.165,.211),vec3(.023,.062,.14),dusk);
      vec3 edge=mix(vec3(.95,.604,.333),vec3(.94,.294,.13),dusk);
      vec3 col=mix(edge,top,smoothstep(0.,.51,h));
      vec2 uv=d.xz/(h+.09)*vec2(2.4,6.);
      uv.x+=clock*.018;
      float c=noise(uv)*.85+.15*noise(uv*4.);
      float clouds=smoothstep(.42,.64,c)*smoothstep(.015,.20,h);
      col=mix(col,mix(vec3(.98,.65,.42),vec3(.156,.241,.282),smoothstep(.28,.65,c)),clouds*.82);
      col+=vec3(1.,.508,.19)*(.65*pow(s,25.)+.85*pow(s,250.));
      col=mix(col,vec3(.178,.26,.286),.64*storm);
      col+=vec3(3.,2.55,1.78)*smoothstep(.99951,.99958,s)*(1.-storm);
      gl_FragColor=vec4(col,1.);
      #include <colorspace_fragment>
    }`
  }))
  sky.renderOrder=-2
  const plane=new T.PlaneGeometry(1150,1150,1,1);plane.rotateX(-Math.PI/2)
  const uniforms={...shared,reflection:{value:target.texture},creature:{value:new T.Vector3()},
    wave:{value:V(0,0,-1)},depth:{value:0},sub:{value:0}}
  const sea=add(scene,plane,new T.ShaderMaterial({
    uniforms,side:T.DoubleSide,
    vertexShader:`varying vec3 world;varying vec4 clipPos;
      void main(){world=(modelMatrix*vec4(position,1.)).xyz;
      clipPos=projectionMatrix*viewMatrix*vec4(world,1.); gl_Position=clipPos;}`,
    fragmentShader:base+`
    varying vec4 clipPos;uniform vec3 creature;
    uniform sampler2D reflection;uniform vec3 wave; uniform float depth;uniform float sub;
    void main(){
      vec2 p=world.xz;vec3 ray=world-cameraPosition;
      float dist=length(ray);vec3 v=ray/dist;
      float t=clock*.74;
      vec2 a=p*vec2(2.16,6.6);
      float ns=noise(a+vec2(-.66*t,t*.72));
      float nr=noise(a*.48+vec2(t*.28,-.85*t));
      float sw=sin(p.x*.61+p.y*2.35+ns*2.+t);
      vec2 slope=vec2((ns-.5)*.24+.022*sw,(nr-.5)*.46+.039*sw);
      slope*= (1.+storm*.72)*(.32+.68*exp(-dist*.012));
      float body=length((p-creature.xz)*vec2(.83,1.));
      float wake=sin(body*10.-clock*4.-nr*3.);
      float foam=smoothstep(.4,.96,wake)*exp(-body*.42)*smoothstep(.53,.69,nr+.12)*(1.-smoothstep(.7,1.7,depth));
      if(wave.z>0.){
        float ring=abs(length(p-wave.xy)-wave.z*4.);
        foam+=exp(-ring*2.)*max(0.,1.-wave.z*.26);
      }
      vec3 normal=normalize(vec3(slope.x,1.,slope.y));
      vec3 ref=reflect(v,normal);
      if(sub>.5){
        float shaft=max(0.,ref.y*-1.);
        gl_FragColor=vec4(mix(vec3(.01,.08,.096),vec3(.28,.50,.38),shaft*(nr+.25)),1.);
      }else{
        vec2 st=clipPos.xy/clipPos.w*.5+.5;
        vec3 refl=texture2D(reflection,clamp(vec2(st.x,1.-st.y)+slope*.36,vec2(.002),vec2(.998))).rgb;
        float f=pow(clamp(1.+v.y,0.,1.),3.);
        vec3 col=mix(vec3(.006,.049,.062),refl,mix(.115,.72,f));
        float spec=glitter(ref);
        col+=vec3(1.,.51,.19)*(1.-storm)*(.31*pow(spec,125.)+2.35*pow(spec,1050.));
        col=mix(col,vec3(.70,.788,.67),clamp(foam,0.,.86));
        gl_FragColor=vec4(col,1.);
      }
      #include <colorspace_fragment>
    }`
  }))
  const mirror=new T.PerspectiveCamera(),clip=new T.Plane(V(0,1,0),0)
  let frame=0
  function reflect(renderer,camera,under,fast){
    uniforms.sub.value=under?1:0
    sky.position.copy(camera.position)
    sea.position.set(camera.position.x,0,camera.position.z)
    if(under||(frame++%2&&fast))return
    mirror.copy(camera)
    mirror.position.y=-camera.position.y
    mirror.rotation.order='YXZ'
    mirror.rotation.x=-camera.rotation.x
    sea.visible=false
    sky.position.copy(mirror.position)
    renderer.clippingPlanes=[clip]
    renderer.setRenderTarget(target);renderer.render(scene,mirror);renderer.setRenderTarget(null)
    renderer.clippingPlanes=[]
    sky.position.copy(camera.position);sea.visible=true
  }
  return {uniforms,reflect,sky,sea}
}
