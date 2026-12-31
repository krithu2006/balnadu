'use strict';

const {faces} = require('./atlas.cjs');
const radians = degrees => degrees*Math.PI/180;
const sin = radians => Math.sin(radians);
const wave = cycles => sin(cycles*2*Math.PI);
const clamp = t => Math.min(1,Math.max(0,t));
const mix = (a,b,t) => a+(b-a)*t;
const ease = t => clamp(t)**2*(3-2*clamp(t));
const step = (t,a,b) => ease((t-a)/(b-a));
const pulse = (t,a,b,c,d) => step(t,a,b)*(1-step(t,c,d));
const raise = (t,a,b) => Math.sin(Math.PI*clamp((t-a)/(b-a)))**2;
const add = ([x,y],[a,b]) => [x+a,y+b];
const sub = ([x,y],[a,b]) => [x-a,y-b];
const lerp = ([x,y],[a,b],t) => [mix(x,a,t),mix(y,b,t)];

function rotate([x,y],degrees) {
  const angle = radians(degrees), c = Math.cos(angle), s = sin(angle);
  return [x*c-y*s,x*s+y*c];
}
const around = (p,pivot,degrees) => add(pivot,rotate(sub(p,pivot),degrees));

// An image's affine bind transform. The two anchor coordinates are texture
// fractions, allowing different limb lengths without moving their pivots.
function bind(pivot, w, h, u0=0.5, v0=0.5, deg=0) {
  return (u,v) => add(pivot,rotate([(u-u0)*w,(v-v0)*h],deg));
}

// Skin a chain by rotating vertices around successive bind pivots. Each bone
// weights the neighbouring rows with a soft falloff, from tip back to root.
function skin(base,bones) {
  return (u,v) => {
    let p = base(u,v);
    for (let i=bones.length-1; i>=0; --i) {
      const [x,y,angle,weight] = bones[i];
      p = around(p,base(x,y),angle*weight(u,v));
    }
    return p;
  };
}

// Foot and shoulder pins. Preserve the paw shape under necessary foreshortening.
function limb(top,bottom,width,height,u0,v0,u1,v1,roll=0) {
  const [dx,dy] = sub(bottom,top);
  const angle = (Math.atan2(dy,dx)-Math.atan2((v1-v0)*height,(u1-u0)*width))*180/Math.PI;
  const topMap = bind(top,width,height,u0,v0,angle);
  const bottomMap = bind(bottom,width,height,u1,v1,roll);
  return (u,v) => lerp(topMap(u,v),bottomMap(u,v),step(v,v0-0.1,v1-0.07));
}

function blink(t,seconds,at) {
  const time = Math.abs(t*seconds-at);
  return time<0.053 ? 'Shut' : time<0.096 ? 'Half' : '';
}

const sockets = ['grip','eye','back','hind','fore','tip'];
class Pose {
  constructor(rig) {
    this.rig = rig;
    this.layers = {};
    this.rx = this.ry = 0;
    this.shadow = [0,rig.shadow,0]; // horizontal centre, width, clearance
    this.points = {};
    this.contact = 3;
  }

  draw(slot,cel,transform) {
    if (cel) this.layers[slot] = [cel,transform];
  }

  point(name,p) { this.points[name] = p; }

  head(frame,{eyes='',lip='',gaze=0}) {
    const spec = faces[this.rig.id];
    const move = (u,v) => {
      const [x0,y0,x1,y1] = spec.eye;
      const x = (u*300-x0)/(x1-x0), y = (v*245-y0)/(y1-y0);
      return frame(u+gaze*0.014*raise(x,0,1)*raise(y,0.22,1.1),v);
    };
    this.draw('head','head',move);
    for (const [feature,expression] of [['eye',eyes],['lip',lip]]) {
      const [x0,y0,x1,y1] = spec[feature];
      this.draw(feature,expression && feature+expression,
        (u,v) => move(mix(x0,x1,u)/300,mix(y0,y1,v)/245));
    }
    const [x0,y0,x1,y1] = spec.eye;
    this.point('eye',frame(mix(x0,x1,0.6)/300,mix(y0,y1,0.65)/245));
  }

  // Turn drawings hand off the silhouette only for the few frames when the
  // animal faces the lens. The hip stays at the same world anchor throughout.
  turn(t, rise) {
    const {x,y,angles,turnHeight,id} = this.rig;
    const progress = Math.min(t,1-t);
    if (progress < 0.205) return;
    // Width, horizontal registration, grip x/y and eye x/y, measured
    // separately on every drawing. Keep the front cel unmirrored through
    // the centre frame so an asymmetric tuft never flicks back and forth.
    const index = progress<0.273?0:progress<0.36?1:progress<0.454?2:3;
    const [w,ax,gx,gy,ex,ey] = angles[index];
    const height = turnHeight*(1-0.031*raise(t,0.08,0.92));
    const frame = bind([x,y-rise],w,height,ax,1);
    const reverse = index===3 && t>=0.5;
    const tail = this.layers.tail;
    this.layers = {};
    if (id==='chintu') {
      // As the pelvis pivots, project the plume behind it. It is fully
      // occluded at the centre, never teleported from one flank to the other.
      const amount = step(progress,0.21,0.50);
      const tucked = bind([x,y-51-rise],378,785,0.51,0.96,-3);
      this.draw('tail','tail',(u,v)=>lerp(tail[1](u,v),tucked(u,v),amount));
    }
    const point = (u,v) => {
      const [px,py] = frame(u,v);
      return [reverse?2*x-px:px,py];
    };
    this.draw('pivot',['profile','quarter','inward','front'][index],point);
    this.point('grip',point(gx,gy));
    this.point('eye',point(ex,ey));
    this.point('back',point(0.38,0.57));
    this.point('hind',point(index===3?0.22:0.36,1));
    this.point('fore',point(index===3?0.65:0.71,1));
    this.point('tip',this.points.grip);
    this.shadow = [0,w*0.76,rise];
    this.contact = rise>0 ? 0 : id==='gajju'?15:id==='chintu'?1:3;
  }
}

const shot = (seconds,opts={}) => ({seconds,...opts});
const loop = (seconds,state='normal') => shot(seconds,{loop:true,from:state,to:state});
const cue = (name,at) => ({name,at});
const hand = (seconds,event,at) => shot(seconds,{
  from:event==='grasp'?'normal':'carrying',
  to:event==='grasp'?'carrying':'normal',
  cues:[cue(event,at)]
});

module.exports = {Pose,sockets,bind,skin,limb,add,sub,around,rotate,lerp,clamp,mix,ease,step,
  pulse,raise,blink,radians,wave,shot,loop,cue,hand};
