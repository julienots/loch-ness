import {build} from 'esbuild'
import {readFileSync as read, writeFileSync, mkdirSync} from 'node:fs'
const text=p=>read(p,'utf8')
const font=(name,w)=>'data:font/woff2;base64,'+read('node_modules/@fontsource/'+name+'/files/'+name+'-latin-'+w+'-normal.woff2').toString('base64')
const css=text('src/style.css').replace('ANTON_FONT',font('anton',400)).replace('MONO_FONT',font('ibm-plex-mono',500))
const js=(await build({entryPoints:['src/app.js'],bundle:true,format:'iife',target:'chrome103',minify:true,write:false,legalComments:'inline'})).outputFiles[0].text
const licenses=['three','@fontsource/anton','@fontsource/ibm-plex-mono'].map(k=>text('node_modules/'+k+'/LICENSE')).join('\n')
const page=text('src/index.html').replace('/* STYLE */',()=>css).replace('/* CODE */',()=>js.replaceAll('</script','<\\/script')).replace('LICENSES',()=>licenses.replaceAll('--','—'))
mkdirSync('dist',{recursive:true})
writeFileSync('dist/index.html',page)
console.log('Nessie, fichier autonome de '+Math.ceil(page.length/1024)+' Kio')
