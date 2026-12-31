'use strict';

// Offline artist checks. Exercise every authored pose on a denser timeline
// than the export, then check the actual binary contact tracks.
const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const {target} = require('./atlas.cjs');
const {sockets} = require('./pose.cjs');
const actors = ['minku','mother','chintu','chikki','gajju'];
const rest = state => ({carrying:'carry',perched:'rest'})[state]||'idle';
const cross = ([x,y],[a,b],[c,d])=>(a-x)*(d-y)-(c-x)*(b-y);
const distance = (a,b)=>Math.hypot(a[0]-b[0],a[1]-b[1]);

for(const id of actors) {
  const recipe = ['mother','minku'].includes(id)?'rabbit':id;
  const {rig,pose}=require('./'+recipe+'.cjs')(id);
  const bytes = fs.readFileSync(path.join(target,id+'.jta'));
  const offset=4+bytes.readUInt32LE();
  const header=JSON.parse(bytes.toString('utf8',4,offset));
  assert.deepEqual(Object.keys(header.clips),Object.keys(rig.clips));
  const samples = new Int16Array(bytes.buffer,bytes.byteOffset+offset,(bytes.length-offset)/2);
  let maxError=0,contacts=0,total=0,triangles=0;
  const check = (action,t,p) => {
    const signature = id+'/'+action+' @ '+t;
    for(const [key,nx,ny] of rig.slots){
      if(!p.layers[key]) continue;
      const fn=p.layers[key][1];
      const grid=[];
      for(let j=0;j<=ny;j++) for(let i=0;i<=nx;i++) grid.push(fn(i/nx,j/ny));
      let sign=0;
      for(let y=0;y<ny;y++) for(let x=0;x<nx;x++){
        const a=y*(nx+1)+x, b=a+nx+1;
        for(const determinant of [cross(grid[a],grid[a+1],grid[b]),
          cross(grid[b+1],grid[b],grid[a+1])]) {
          if(Math.abs(determinant)<1e-6) continue;
          if(sign && sign!==Math.sign(determinant)) throw Error(signature+' folded '+key);
          sign=Math.sign(determinant);
          triangles++;
        }
      }
    }
    total++;
  };
  for(const [key,d] of Object.entries(rig.clips)) {
    const clip=header.clips[key];
    for(const t of [0,1]){
      const p=pose(key,t,d),other=rest(t===0?clip.from:clip.to);
      const q=pose(other,0,rig.clips[other]);
      for(const [k,nx,ny] of rig.slots){
        assert.equal(p.layers[k]?.[0],q.layers[k]?.[0],key+' joined '+k);
        if(!p.layers[k]) continue;
        for(let y=0;y<=ny;y++) for(let x=0;x<=nx;x++){
          const u=x/nx,v=y/ny;
          const delta=distance(p.layers[k][1](u,v),q.layers[k][1](u,v));
          maxError=Math.max(maxError,delta);
          if(delta>0.0625) throw Error(key+' discontinuous at '+t+' '+k);
        }
      }
    }
    for(let i=0;i<=clip.steps*2;i++){
      const t=i/(clip.steps*2), p=pose(key,t,d);
      check(key,t,p);
      if(i%2) continue;
      const begin=(clip.start+i/2)*header.stride;
      const get=j=>samples[begin+j]/16;
      assert(Math.abs(get(0)-p.rx)<=1/32 && Math.abs(get(1)-p.ry)<=1/32);
      if(d.lift!==undefined && p.contact) {
        // A step must not translate when any foot is loaded.
        assert(get(0)===0 || get(0)===d.travel,'travel under load '+key);
        if(id==='chintu'){
          const pin=pose('idle',0,rig.clips.idle).points.hind;
          assert(distance(p.points.hind,pin)<1e-5,'moving loaded toe '+key);
        }
        contacts++;
      }
      if(key==='walk'){
        for(const [joint,bit] of [['hind',1],['fore',2]]){
          if((p.contact&bit)===0) continue;
          const index=6+sockets.indexOf(joint)*2;
          const base=pose('idle',0,rig.clips.idle).points[joint][0]-rig.x;
          const shifted=get(index)+get(0)-base;
          assert(Math.min(Math.abs(shifted),Math.abs(shifted-300))<=0.0625,'pin '+joint);
          contacts++;
        }
      }
    }
  }
  if(rig.clips.collect){
    const at=key=>pose(key,rig.clips[key].cues[0].at,rig.clips[key]).points.grip;
    const [x,y]=at('collect');
    assert(distance(at('place'),[x,y])<1,'transfer position');
    const depth=(id==='minku'?0.14*0.87:0.178*0.35)*229/201*rig.height;
    assert(Math.abs(y+depth-rig.y)<2,'fruit height '+id);
  }
  console.log(JSON.stringify({id,actions:Object.keys(rig.clips).length,bakedSamples:samples.length/header.stride,
    poses:total,nondegenerateTriangles:triangles,maxJoinError:+maxError.toFixed(5),pinnedContactChecks:contacts}));
}
