'use strict';

const fs = require('node:fs/promises');
const path = require('node:path');
const { atlas, target } = require('./atlas.cjs');
const { sockets, sub } = require('./pose.cjs');

// JTA1 = header size (4 bytes, little-endian), UTF-8 JSON padded to an even
// offset, then fixed-stride, signed 16-bit frame records. Atlas ids start at 1.
// Times are in seconds. Coordinates are signed sixteenths of a model pixel.
function encode({rig,pose}, sheet) {
  const {clips,slots,...actor} = rig;
  const names = Object.keys(sheet.rects);
  const header = {format:'JTA1',...actor,sheet,sockets,slots,clips:{}};
  const records = [];
  const origin = [rig.x,rig.y];
  const q = v => {
    const n = Math.round(v*16);
    if (!Number.isSafeInteger(n) || n < -32768 || n > 32767) {
      throw Error(rig.id+' vertex out of range '+v);
    }
    return n;
  };
  for (const [action,def] of Object.entries(clips)) {
    const {seconds, from='normal', to=from, loop=false, cues=[]} = def;
    // Put takeoff, landing and every walking footfall exactly on a sample.
    // A smoothed root either side of a contact causes visible skating.
    let steps = Math.max(2,Math.round(seconds*30));
    if (def.lift!==undefined) steps = seconds>1 ? 100 : 50;
    if (action==='walk') steps=100;
    if (actor.id==='chikki') steps=Math.round(seconds*60);
    if (action==='turn' || action==='carryTurn') steps=Math.round(seconds*30)*2;
    const start = records.length;
    for (let frame=0; frame<=steps; frame++) {
      const p = pose(action,frame/steps,def);
      const row = [q(p.rx),q(p.ry),...p.shadow.map(q),p.contact];
      for (const name of sockets) {
        if (!p.points[name]) throw Error('Missing socket '+name);
        row.push(...sub(p.points[name],origin).map(q));
      }
      let used = 0;
      for (const [key] of slots) {
        const cel = p.layers[key]?.[0];
        const index = cel ? names.indexOf(cel)+1 : 0;
        if (cel && !index) throw Error('Unknown cel '+cel);
        row.push(index);
        if (cel) used++;
      }
      if (!used || used!==Object.keys(p.layers).length) throw Error('Check draw slots '+action);
      for (const [key,nx,ny] of slots) {
        const fn = p.layers[key]?.[1];
        for (let j=0;j<=ny;j++) for (let i=0;i<=nx;i++) {
          if (fn) row.push(...sub(fn(i/nx,j/ny),origin).map(q));
          else row.push(0,0);
        }
      }
      if (!header.stride) header.stride = row.length;
      if (row.length!==header.stride) throw Error('Unstable mesh layout '+rig.id);
      records.push(row);
    }
    if (loop && records[start].some((v,i)=>v!==records.at(-1)[i])) {
      throw Error(action+' loop does not close');
    }
    header.clips[action] = {start,steps,seconds,loop,from,to,cues};
  }
  const metadata = Buffer.from(JSON.stringify(header));
  const offset = 4+metadata.length+metadata.length%2;
  const buf = Buffer.alloc(offset+records.length*header.stride*2,32);
  buf.writeUInt32LE(offset-4);
  metadata.copy(buf,4);
  let at = offset;
  for (const row of records) for (const v of row) {
    buf.writeInt16LE(v,at);
    at+=2;
  }
  console.log(rig.id,Object.keys(clips).length+' motions',records.length+' samples',buf.length+' bytes');
  return buf;
}

async function bake(id, motionOnly) {
  const file = path.join(target,id+'.jta');
  if (id==='forage') {
    const sheet = await atlas(id);
    await fs.writeFile(path.join(target,id+'.json'), JSON.stringify(sheet)+'\n');
    return;
  }
  let sheet;
  if (motionOnly) {
    const current = await fs.readFile(file);
    sheet = JSON.parse(current.toString('utf8',4,current.readUInt32LE()+4)).sheet;
  } else {
    sheet = await atlas(id);
  }
  const build = require('./'+(['mother','minku'].includes(id)?'rabbit':id)+'.cjs');
  await fs.writeFile(file,encode(build(id),sheet));
}

(async()=>{
  const args = process.argv.slice(2);
  const names = args.filter(v=>!v.startsWith('--'));
  const list = names.length ? names : ['minku','mother','chintu','chikki','gajju','forage'];
  for (const id of list) await bake(id,args.includes('--motion'));
})();
