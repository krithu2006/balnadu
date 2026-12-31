'use strict';

const fs = require('node:fs/promises');
const path = require('node:path');
const sharp = require('sharp');
const islands = require('./islands.cjs');

const target = path.resolve(__dirname, '../../../assets/jina_trails/characters');
const cuts = {
  minku:  ['spine','head','thigh','swept','ear','arm','tail','foot'],
  mother: ['spine','thigh','head','swept','ear','arm','tail','foot'],
  chintu: ['tail','spine','head','thigh','arm','foot'],
  gajju:  ['spine','head','thigh','ear','arm','trunk','tail'],
  chikki: ['forewing','hindwing','thorax','dorsal'],
  forage: ['pouch','basket','plum','twig'],
};
const turns = {minku:[0,1,2,3], mother:[1,2,0,3], chintu:[2,1,0,3], gajju:[0,2,1,3]};

// Registration in the head's 300 x 245 construction frame. Isolate the lids,
// brows and muzzle from the expression keys. Never replace the skull or coat.
const faces = {
  minku:  { order:[2,3,0,1], eye:[72,44,199,167], lip:[190,132,264,199], shut:[134,147,136], dx:-3 },
  mother: { order:[1,2,3,0], eye:[68,12,199,142], lip:[189,141,259,210], shut:[100,118,116], dx:1 },
  chintu: { order:[3,1,2,0], eye:[87,42,197,150], lip:[180,137,248,201], shut:[115,134,120], dx:-1 },
  gajju:  { order:[0,1,3,2], eye:[134,40,247,168], lip:[181,157,274,226], shut:[132,145,137], dx:0 },
};

async function expressions(id, sprites) {
  const spec = faces[id], { extract } = await islands(id+'-expressions');
  const { width, height } = await sharp(sprites.head).metadata();
  for (let i = 0; i < 4; ++i) {
    const cel = await extract(spec.order[i]).png().toBuffer();
    const data = await sharp(cel).resize(width,height,{fit:'fill'}).raw().toBuffer();
    const suffix = ['Shut','Joy','Worried','Wide'][i];
    for (const feature of ['eye','lip']) {
      if (i === 0 && feature === 'lip') continue;
      const [x0,y0,x1,y1] = spec[feature], w = x1-x0, h = y1-y0;
      const tw = Math.round(width*w/300), th = Math.round(height*h/245);
      for (const half of (i === 0 ? [false,true] : [false])) {
        const out = Buffer.alloc(tw*th*4);
        for (let y=0; y<th; ++y) for (let x=0; x<tw; ++x) {
          const u = (x+0.5)/tw, v = (y+0.5)/th;
          const sx = x0 + w*u - spec.dx, sy = y0 + h*v;
          const feather = Math.min(1, Math.min(u,1-u)*w/14, Math.min(v,1-v)*h/12);
          const [a,b,c] = spec.shut;
          const edge = a*(1-u)**2 + 2*b*u*(1-u)+c*u*u;
          const sampleY = half ? sy+Math.min(1,v*2.2)*23 : sy;
          if (half && sampleY > edge+6) continue;
          const src = (Math.floor(sampleY*height/245)*width+Math.floor(sx*width/300))*4;
          const dst = (y*tw+x)*4;
          out.writeUInt32LE(data.readUInt32LE(src),dst);
          out[dst+3] = Math.round(out[dst+3] * feather);
        }
        sprites[feature+(half?'Half':suffix)] =
          await sharp(out,{raw:{width:tw,height:th,channels:4}}).png().toBuffer();
      }
    }
  }
}

// Pack non-rotated cels. Reserve clear gutters even at the outside edges
// and choose the lowest allocated pixel count that fits 2048 px hardware.
function pack(sprites) {
  const padding = 6;
  const boxes = sprites.slice().sort((a,b) => b.height-a.height || b.width-a.width);
  let best;
  for (let width=256; width<=2048; width+=32) {
    const top = new Uint16Array(width);
    const rects = {};
    for (const {name,width:w,height:h} of boxes) {
      let x = 0, y = Infinity;
      const span = w+2*padding;
      for (let i=0; i+span<=width;) {
        let max = 0, next = i+span;
        for (let k=i; k<i+span; k++) {
          if (top[k] > max) max = top[k];
          if (k>i && top[k]!==top[k-1]) next = Math.min(next,k);
        }
        if (max<y) { x=i; y=max; }
        i=next;
      }
      if (y+h+padding*2>2048) break;
      top.fill(y+h+padding*2,x,x+span);
      rects[name] = [x+padding,y+padding,w,h];
    }
    if (Object.keys(rects).length !== boxes.length) continue;
    const height = Math.ceil(Math.max(...top)/4)*4;
    if (!best || width*height < best.width*best.height) best = {width,height,rects};
  }
  if (!best) throw Error('Atlas exceeds 2048 px');
  return best;
}

async function atlas(id) {
  const { extract, list } = await islands(id==='forage' ? id : id+'-parts');
  if (list.length!==cuts[id].length) throw Error('Check cuts for '+id);
  const images = {};
  for (const [index,name] of cuts[id].entries()) {
    if (name === 'dorsal') continue; // Construction view only.
    const cel = extract(index, id==='forage' ? 0.55 : 1);
    if (['minku','mother','gajju'].includes(id) && ['arm','thigh','trunk'].includes(name)) {
      // Feather the proximal joint inside the painted torso. Keep paw edges
      // opaque and let the underlying coat run smoothly across the shoulder.
      const {data,info:{width,height}} = await cel.raw().toBuffer({resolveWithObject:true});
      const rows = Math.floor(height*(name==='trunk'?0.31:name==='thigh'?0.23:0.24));
      for(let y=0;y<rows;y++) for(let x=0;x<width;x++) {
        const t = y/rows;
        const offset = 4*(y*width+x)+3;
        data[offset] = Math.round(data[offset]*t*t*(3-2*t));
      }
      images[name]=await sharp(data,{raw:{width,height,channels:4}}).png().toBuffer();
    } else images[name] = await cel.png().toBuffer();
  }
  if (id === 'chikki') {
    const keys = await islands('chikki-angles');
    images.front = await keys.extract(3).png().toBuffer();
    images.quarter = await keys.extract(0).png().toBuffer();
  }
  if (turns[id]) {
    const keys = await islands(id+'-pivot');
    for (const [i,name] of ['profile','quarter','inward','front'].entries()) {
      images[name] = await keys.extract(turns[id][i]).png().toBuffer();
    }
    await expressions(id,images);
  }
  const sprites = await Promise.all(Object.entries(images).map(async ([name,input]) =>
    ({name, input, ...await sharp(input).metadata()})));
  const {width,height,rects} = pack(sprites);
  await fs.mkdir(target,{recursive:true});
  await sharp({create:{width,height,channels:4,background:'#00000000'}})
    .composite(sprites.map(({name,input}) => ({ input, left:rects[name][0], top:rects[name][1] })))
    .webp({ lossless:true, effort:5 }).toFile(path.join(target,id+'.webp'));
  console.log(id, width, height, 'RGBA', (width*height/262144).toFixed(2), 'MiB');
  return {width,height,rects};
}

module.exports = {atlas, target, faces};
