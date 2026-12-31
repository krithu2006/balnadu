'use strict';

const {Pose,bind,skin,add,lerp,rotate,clamp,step,pulse,raise,blink,wave,shot,loop,cue,hand} =
  require('./pose.cjs');

const scamper = (seconds,travel,lift,launch=0.28,landing=0.72) => shot(seconds,{
  travel,lift,launch,landing,cues:[cue('liftOff',launch),cue('touchDown',landing)]
});

module.exports = function chintu() {
  const rig={
    id:'chintu',x:600,y:1140,height:1070,width:1210,scale:0.76,
    shadow:601,turnHeight:827,
    angles:[
      [758,0.285,0.727,0.55,0.692,0.17],[707,0.317,0.745,0.57,0.632,0.18],
      [635,0.39,0.755,0.58,0.56,0.18],[500,0.51,0.52,0.58,0.67,0.18]
    ],
    slots:[
      ['tail',4,14],['farFoot',1,1,0.82],['farArm',2,2,0.80],
      ['spine',3,5],['thigh',2,2],['foot',1,1],['arm',2,2],
      ['head',8,7],['eye',5,4],['lip',1,1],['pivot',1,1]
    ],
    clips:{
      idle:loop(4.55),blink:shot(0.36),tail:shot(1.76),sit:shot(1.9),
      hop:scamper(0.53,493,135),scamper:scamper(0.45,746,152),
      stop:shot(0.65),turn:shot(0.72,{cues:[cue('face',0.5)]}),
      collect:hand(1.05,'grasp',0.54),carry:loop(2,'carrying'),
      // Match Minku's loaded stride and flight window in world units.
      carryHop:{...scamper(0.67,802.5,171.3,0.34,0.68),from:'carrying',to:'carrying'},
      carryTurn:shot(0.84,{from:'carrying',to:'carrying',cues:[cue('face',0.5)]}),
      place:hand(1.21,'release',0.54),pile:hand(1.07,'release',0.56),
      share:hand(1.57,'release',0.56),inspect:shot(1.44,{cues:[cue('inspect',0.52)]}),
      think:shot(1.6),listen:shot(1.3),concern:shot(1.55),happy:shot(1.24),
      brace:shot(1.6,{cues:[cue('support',0.42),cue('releaseSupport',0.71)]}),
      point:shot(1.32,{cues:[cue('indicate',0.42)]}),
      farewell:shot(1.85),settle:shot(1.07)
    }
  };

  function pose(name,t,def) {
    const p = new Pose(rig);
    const act = (...names) => names.includes(name)?1:0;
    const peak = pulse(t,0.03,0.35,0.65,0.99);
    const wavelet = n=>wave(n*t)*raise(t,0,1);
    const idle = act('idle','carry');
    const air = !!def.lift;
    const phase = air ? clamp((t-def.launch)/(def.landing-def.launch)) : 0;
    const pivot = act('turn','carryTurn');
    const bounce = pivot*raise(t,0.20,0.8)*57;
    const lift = (air?4*def.lift*phase*(1-phase):0)+bounce;
    const push = air?raise(t,0.13,0.51):0;
    const tuck = air?raise(t,0.35,0.73):0;
    const spring = air?raise(t,0.01,0.27)+raise(t,0.66,0.96):act('stop')*raise(t,0,0.54);
    const grab = act('place','collect')*pulse(t,0.03,0.46,0.61,0.97);
    const give = act('share','pile')*pulse(t,0.03,0.41,0.66,1);
    const receive = act('collect')*step(t,0.61,0.97);
    const hold = act('carry','carryHop','carryTurn')+receive + act('share','place','pile')*(1-step(t,0.02,0.42));
    const point = act('point','brace','farewell')*pulse(t,0,0.4,0.73,1);
    const brace = point*act('brace'), bye=point*act('farewell');
    const sway = act('tail','farewell','listen')*wavelet(1.45);
    const joy = act('happy','farewell')*peak;
    const sit = act('sit','settle')*peak;
    const listen = act('listen')*peak;
    const think = act('think')*peak;
    const concern = act('concern')*peak;
    const sniff = act('inspect')*peak;
    const breath = idle ? raise(t%0.5,0,0.5) : 0.35*raise(t,0,1);
    const lean = grab+0.42*give+0.61*sniff;
    p.rx = (def.travel||0)*phase;
    p.contact = (air && t>=def.launch && t<def.landing) || bounce>0 ? 0 : 1;
    p.shadow = [13,rig.shadow*(1+0.22*lean+0.05*spring),lift];

    const hip = add([559,911],[26*lean-15*spring+42*push, -lift+24*spring+18*sit-6*breath]);
    const tilt = 28*lean+8*spring+3.5*push+9*tuck-4*listen+4*think-4*joy-6*brace;
    const body = bind(hip,590,590*(1-0.06*spring-0.032*sit+0.009*breath),0.31,0.7,tilt);
    p.draw('spine','spine',body);
    p.point('back',body(0.415,0.53));

    // The proximal tail balances the spine. The tip travels on a second,
    // delayed arc so its change in direction never coincides with the hips.
    const root = add(hip,[-73,117]);
    const delay = air?raise(t,0.25,0.64)-0.72*raise(t,0.61,0.98):0;
    const flick = (act('tail','farewell')*wave(1.5*t-0.21)+0.25*idle*wave(2*t))*raise(t,0,1);
    const tail = bind(root,558,1053,0.64,0.91,
      -7*lean-8*push+5*spring-3*concern+3*breath+7*sway-6*sit+3*listen);
    p.draw('tail','tail',skin(tail,[
      [0.24,0.71,-10*delay+6*sway+4*joy-4*tuck+3*flick,(_,v)=>step(1-v,0.17,0.56)],
      [0.58,0.40,13*flick+7*delay+4*concern-6*joy,(_,v)=>step(1-v,0.52,0.89)],
      [0.59,0.17,-7*flick+4*sway,(u,v)=>step(1-u,0.32,0.94)*step(1-v,0.60,0.81)]
    ]));

    // Roll about the loaded toe. Trail and tuck only after the toe is free.
    const free = pulse(phase,0,0.28,0.72,1);
    const foot = add([731,1137],[(-109*push+60*tuck)*free,-lift-65*tuck*free]);
    const rotation = air ? 19*raise(t,0.18,0.62) : 0;
    p.draw('farFoot','foot',bind(add(foot,[89,-19]),290,77,0.83,0.96,rotation));
    p.draw('thigh','thigh',bind(add(hip,[3-29*push+11*tuck,55-13*spring]),
      310,342,0.52,0.51,-13*push+6*tuck+3*lean));
    p.draw('foot','foot',bind(foot,326,85,0.83,0.96,rotation));
    p.point('hind',foot);

    const shoulder=body(0.684,0.392);
    const armAngle = 4+21*grab-21*hold-12*give+17*act('pile')*give-27*point-17*brace+
      bye*(13*wavelet(2.2)-6)+6*think+18*push-12*tuck-3*listen+4*sniff;
    const arm = bind(add(shoulder,[20*give,0]),307+43*give,171,0.20,0.28,armAngle);
    const reach=arm(0.933,0.56);
    const handoff=add(reach,[9,-9]);
    const target=lerp(handoff,[1062,1064],grab);
    const tip=add(target,[-9,9]);
    const wrist = (u,v)=>lerp(arm(u,v),add(tip,rotate([(u-0.933)*307,(v-0.56)*171],armAngle)),
      step(u,0.21,0.83));
    p.point('fore',tip);
    p.point('grip',target);
    const near=hold+grab+give;
    const otherHand=lerp(add(shoulder,[211,37-17*listen-53*brace]),add(target,[56,-19]),Math.min(1,near));
    p.draw('farArm','arm',bind(otherHand,283,153,0.86,0.54,armAngle*0.72));
    p.draw('arm','arm',wrist);

    const neck = add(body(0.707,0.14),[
      12+32*sniff+16*give-10*hold+20*listen, -7+13*spring+16*concern+26*sniff-25*joy-12*listen-9*breath
    ]);
    const angle = 24*grab+17*sniff+7*give+8*hold-11*listen+13*think-8*joy+9*concern
      +9*tuck-6*push+6*spring+1.7*idle*wave(t*2)+3.8*sniff*wavelet(3);
    const head=bind(neck,532,313,0.20,0.76,angle);
    const eyes=blink(t,def.seconds,({idle:1.7,blink:0.18,think:1.04,listen:0.18,settle:0.53})[name]??-1)
      || (joy>0.52?'Joy':concern>0.36?'Worried':listen>0.55?'Wide':'');
    p.head(head,{eyes,lip:joy>0.53?'Joy':concern>0.32?'Worried':'',gaze:listen-think});
    p.point('tip',head(0.792,0.53));
    if(pivot) p.turn(t,bounce);
    return p;
  }
  return {rig,pose};
};
