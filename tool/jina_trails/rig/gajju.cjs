'use strict';

const {Pose,bind,skin,limb,add,lerp,step,pulse,raise,blink,wave,shot,loop,cue} =
  require('./pose.cjs');

// A lateral-sequence walk. Each foot moves from one world pin to the
// next during its own swing. At least two feet bear weight throughout.
const steps = [
  ['thigh',190,0.00,0.31], ['arm',615,0.20,0.51],
  ['farThigh',373,0.46,0.77], ['farArm',795,0.69,1.00],
];
module.exports = function gajju(){
  const rig={
    id:'gajju',x:600,y:1080,height:900,width:1220,scale:1.94,
    shadow:920,turnHeight:894,
    angles:[
      [1084,0.475,0.974,0.68,0.794,0.28],[995,0.472,0.975,0.704,0.746,0.27],
      [840,0.49,0.94,0.679,0.657,0.268],[667,0.516,0.61,0.69,0.67,0.28]
    ],
    slots:[
      ['tail',1,6],['farThigh',3,9,0.76],['farArm',3,9,0.84],
      ['spine',4,3],['thigh',3,9],['arm',3,9],['head',8,7],['eye',4,4],
      ['lip',1,1],['trunk',5,17],['ear',4,4],['pivot',1,1]
    ],
    clips:{
      idle:loop(5.4),breathe:shot(3.04),blink:shot(0.46),ears:shot(1.7),trunk:shot(2.17),
      lookAhead:shot(1.95),listen:shot(1.84),think:shot(2.18),turn:shot(1.18,{cues:[cue('face',0.5)]}),
      walk:shot(1.95,{cues:steps.map(s=>cue('footfall',s[3]))}),
      stop:shot(0.86),happy:shot(1.75),celebrate:shot(2.1),
      interact:shot(1.86,{cues:[cue('touch',0.55)]}),invite:shot(2.15,{cues:[cue('indicate',0.48)]}),
      farewell:shot(2.3),settle:shot(1.6),concern:shot(1.83)
    }
  };
  function pose(name,t,def){
    const p=new Pose(rig);
    const act=(...names)=>names.includes(name)?1:0;
    const peak=pulse(t,0.025,0.36,0.63,0.97);
    const walk=act('walk');
    const turning=act('turn');
    const cycle=n=>wave(t*n);
    const beat=n=>cycle(n)*raise(t,0,1);
    const joy=act('happy','celebrate','farewell')*peak;
    const cheer=act('celebrate')*peak;
    const turn=turning*pulse(t,0.02,0.38,0.62,0.98);
    const stop=act('stop','settle')*raise(t,0,0.68);
    const think=act('think')*peak, listen=act('listen')*peak;
    const worry=act('concern')*peak;
    const breath=act('idle','breathe')?
      (1-Math.cos(2*Math.PI*t*(name==='idle'?2:1)))*0.5:0.38*raise(t,0,1);
    const invite=act('invite')*peak;
    const bye=act('farewell')*peak;
    const reach=act('interact')*pulse(t,0.03,0.44,0.63,0.99);
    const look=act('lookAhead')*peak;
    const sway=act('trunk')*beat(1.29)+0.31*act('idle')*cycle(1);
    const flap=act('ears')*(raise(t,0,0.55)+0.72*raise(t,0.47,1));
    const shift=walk*beat(2);
    const stride=300;
    p.rx=walk*stride*(0.52*t+0.48*step(t,0,1));
    const torso=add([496,566],[15*shift+11*stop-9*turn+13*reach,
      11*walk*beat(4)+9*stop+4*turn-6*breath-7*cheer*raise(t,0.1,0.6)]);
    const spine=bind(torso,735-44*turn,509+6*breath,0.5,0.50,
      1.6*shift+2*stop+1.8*reach-1.5*joy);
    p.draw('spine','spine',spine);
    p.point('back',spine(0.49,0.16));
    const tail=bind(spine(0.122,0.327),96,385,0.76,0.04,
      22+5*shift+6*beat(1.5)*act('idle','happy')+4*turn);
    p.draw('tail','tail',skin(tail,[[0.34,0.48,8*shift-8*beat(1.4),(_,v)=>step(v,0.34,0.91)]]));

    p.contact=0;
    for(const [i,[slot,pin,a,b]] of steps.entries()){
      const front=i%2===1, far=i>=2;
      const swing=walk*raise(t,a,b);
      const land=walk*step(t,a,b);
      const weight=turning*raise(t,front?0.04:0.68,front?0.32:0.96);
      const foot=[pin+stride*land-p.rx+(front?-1:1)*55*weight,1077-(far?21:0)-51*swing-27*weight];
      const root=spine(front?(far?0.834:0.715):(far?0.32:0.164),0.63+(far?-0.022:0));
      const bone=limb(root,foot,front?202:277,front?570:564,
        front?0.51:0.60,0.22,front?0.51:0.385,0.991,front?6*swing:-5*swing);
      // Shallow knee and wrist arcs soften the lifting foot.
      p.draw(slot,front?'arm':'thigh',(u,v)=>
        add(bone(u,v),[(front?1:-1)*27*swing*raise(v,0.20,0.89),0]));
      if(!far) p.point(front?'fore':'hind',foot);
      if(swing<1e-5 && weight<1e-5) p.contact|=1<<i;
    }

    const nod = 6*act('settle','invite','farewell')*raise(t,0.12,0.62);
    const headAngle = 2.4*shift+6*think-6*listen-5*look+8*reach+6*worry-7*joy+nod+4*stop+3*turn;
    const neck=add(spine(0.845,0.25),[
      12+15*look+19*reach-25*turn,-13+23*think+18*reach+14*worry-12*listen-18*joy+4*shift
    ]);
    const head=bind(neck,513,425,0.28,0.592,headAngle);
    const eyes = blink(t,def.seconds,({idle:1.37,blink:0.23,think:0.88,settle:0.67,listen:0.31})[name]??-1) ||
      (joy>0.55?'Joy':worry>0.44?'Worried':look>0.65?'Wide':'');
    p.head(head,{eyes,lip:joy>0.61?'Joy':'',gaze:look-think});
    const ear=bind(head(0.344,0.435),254+39*flap+24*listen,343,0.89,0.37,
      headAngle-4-13*flap+7*think+5*shift-8*joy+3*breath);
    p.draw('ear','ear',skin(ear,[
      [0.72,0.53,9*flap+5*shift-5*listen,(_,v)=>step(v,0.35,0.97)]
    ]));

    // Five overlapping bones progress from the nasal bridge to the single
    // raised finger. The tip curls later than the base, without scaling it.
    const root=bind(head(0.881,0.76),242,445,0.335,0.154,
      headAngle*0.48-11*sway+6*think-9*invite-17*cheer-9*bye+4*shift-4*reach);
    const after=act('trunk','celebrate','farewell')*raise(t,0.22,0.89);
    const gesture=-16*invite-14*cheer-8*bye+6*shift-9*sway;
    const trunk=skin(root,[
      [0.37,0.22,gesture+3*think,(_,v)=>step(v,0.11,0.47)],
      [0.40,0.403,gesture*0.63-10*after+4*worry+7*reach,(_,v)=>step(v,0.29,0.64)],
      [0.426,0.59,-12*after+8*reach+3*breath+4*shift,(_,v)=>step(v,0.46,0.78)],
      [0.48,0.745,-15*bye*beat(2)-7*cheer+16*reach+7*sway,(_,v)=>step(v,0.65,0.91)],
      [0.69,0.913,11*reach-10*invite+8*bye*beat(2),(u,v)=>step(u,0.58,0.94)*step(v,0.52,0.78)]
    ]);
    p.draw('trunk','trunk',trunk);
    p.point('tip',trunk(0.937,0.832));
    p.point('grip',p.points.tip);
    p.shadow=[-90,rig.shadow*(1-0.19*turn),0];
    if(turning) p.turn(t,0);
    return p;
  }
  return {rig,pose};
};
