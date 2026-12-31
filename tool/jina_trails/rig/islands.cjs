'use strict';

const sharp = require('sharp');
const path = require('node:path');

// Label the painted islands once at export. The surrounding low-alpha fringe
// belongs to the same cel, including any whiskers which cross the trim box.
async function islands(id) {
  const source = path.resolve(__dirname, '../art/' + id + '.png');
  const { data, info: { width: w, height: h } } =
    await sharp(source).ensureAlpha().raw().toBuffer({ resolveWithObject: true });
  const n = w * h, tags = new Int32Array(n), queue = new Int32Array(n);
  const list = [];
  let label = 0;
  const offsets = [-w-1,-w,-w+1,-1,1,w-1,w,w+1];
  for (let i = 0; i < n; ++i) {
    if (tags[i] || data[4*i+3] < 32) continue;
    let start = 0, end = 1, left = w, top = h, right = 0, bottom = 0;
    queue[0] = i;
    tags[i] = ++label;
    while (start < end) {
      const p = queue[start++], y = Math.floor(p/w), x = p % w;
      left = Math.min(x,left); right = Math.max(x,right);
      top = Math.min(y,top); bottom = Math.max(y,bottom);
      for (const step of offsets) {
        const j = p + step;
        if (tags[j] || j < 0 || j >= n || Math.abs(j%w - x) > 1 || data[4*j+3] < 32) continue;
        queue[end++] = j;
        tags[j] = label;
      }
    }
    if (end > 500) list.push({ label, left, top, right, bottom, pixels:end });
  }
  list.sort((a,b) => b.pixels-a.pixels);
  function extract(index, scale = 1) {
    const { label, left, top, right, bottom } = list[index];
    const width = right-left+5, height = bottom-top+5;
    const raw = Buffer.alloc(width * height * 4);
    for (let y = 0; y < height; y++) {
      for (let x = 0; x < width; x++) {
        const sx = x+left-2, sy = y+top-2;
        if (sx < 0 || sx >= w || sy < 0 || sy >= h) continue;
        const i = sy*w+sx, a = data[4*i+3];
        if (a < 4) continue;
        if (tags[i] !== label && !(a < 32 && offsets.some(d => tags[i+d] === label))) continue;
        raw.writeUInt32LE(data.readUInt32LE(i*4), (width*y+x)*4);
      }
    }
    return sharp(raw, {raw:{width,height,channels:4}})
      .resize(Math.round(width * scale), Math.round(height * scale), {fit:'fill'});
  }
  return { list, extract };
}

module.exports = islands;
if (require.main === module) (async () => {
  for (const id of require('node:fs').readdirSync(path.join(__dirname,'../art'))) {
    const { list } = await islands(id.slice(0,-4));
    console.log(id, list.map(({ left, top, right, bottom }, i) =>
      i+'='+[left,top,right,bottom].join(',')).join(' '));
  }
})();
