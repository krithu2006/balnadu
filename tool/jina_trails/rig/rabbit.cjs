'use strict';

const {Pose,bind,skin,limb,add,sub,around,rotate,lerp,clamp,mix,step,pulse,
  raise,blink,wave,shot,loop,cue,hand} = require('./pose.cjs');

const jump = (seconds,travel,lift,carry=false) => shot(seconds,{
  travel, lift, from:carry?'carrying':'normal', to:carry?'carrying':'normal',
  cues:[cue('push',0.20),cue('liftOff',0.34),cue('touchDown',0.68),cue('gather',0.84)]
});

const common = {
  idle:loop(4.8), breathe:shot(2.3), blink:shot(0.4),
  listen:shot(1.55), lookAhead:shot(1.4), ears:shot(1.25),
  turn:shot(0.70,{cues:[cue('face',0.5)]}), nod:shot(1.1),
  settle:shot(0.83)
};
const minku = {
  ...common, lookBack:shot(1.45), sniff:shot(1.15),
  start:shot(0.45,{cues:[cue('ready',0.6)]}),
  slowHop:jump(0.77,565,132), hop:jump(0.55,849,201), quickHop:jump(0.47,1060,215),
  retreat:jump(0.73,-382,109), land:shot(0.43,{cues:[cue('gather',0.38)]}),
  stop:shot(0.60), sit:shot(1.75), rest:shot(3.8),
  think:shot(1.95), curious:shot(1.4), happy:shot(1.22),
  surprise:shot(1.0), concern:shot(1.72),
  collect:hand(1.17,'grasp',0.53), carry:loop(2.3,'carrying'),
  // The two carriers advance 0.57 of one reference height on the same beat.
  carryHop:jump(0.67,684,146,true),
  carryTurn:shot(0.80,{from:'carrying',to:'carrying',cues:[cue('face',0.5)]}),
  sag:shot(1.1,{from:'carrying',to:'carrying'}), place:hand(1.28,'release',0.56),
  offer:hand(1.38,'release',0.57), inspect:shot(1.67,{cues:[cue('inspect',0.52)]}),
  interact:shot(1.2,{cues:[cue('touch',0.53)]}), point:shot(1.55,{cues:[cue('indicate',0.48)]}),
  brace:shot(1.75,{cues:[cue('support',0.41),cue('releaseSupport',0.69)]}),
  celebrate:jump(1.07,0,198)
};
const mother = {
  ...common, talk:shot(2.73), reassure:shot(1.98), farewell:shot(2.45), lean:shot(1.8),
  concern:shot(1.9), happy:shot(1.66)
};

function rabbit(id) {
  const adult = id==='mother';
  const rig = {
    id, x:600, y:1200, height:1200, scale:adult?1.24:1, width:1210,
    shadow:adult?905:820, turnHeight:adult?1160:1153,
    angles:adult?[
      [1117,0.48,0.91,0.48,0.80,0.39],[1028,0.47,0.87,0.49,0.75,0.39],
      [912,0.48,0.844,0.48,0.68,0.37],[791,0.55,0.56,0.49,0.68,0.386]
    ]:[
      [1094,0.487,0.92,0.513,0.788,0.43],[1001,0.468,0.869,0.512,0.737,0.441],
      [904,0.489,0.82,0.513,0.659,0.42],[672,0.556,0.576,0.509,0.673,0.42]
    ],
    slots:[
      ['tail',1,1], ['farFoot',1,1,0.85], ['farArm',2,6,0.84],
      ['spine',5,3], ['thigh',2,2], ['foot',1,1], ['arm',3,8],
      ['ear',2,6], ['swept',6,2], ['head',8,7], ['eye',5,4], ['lip',1,1],
      ['pivot',1,1]
    ],
    clips:adult?mother:minku
  };

  function pose(name,t,def) {
    const p = new Pose(rig), seconds = def.seconds;
    const act = (...names) => names.includes(name) ? 1 : 0;
    const peak = pulse(t,0.04,0.36,0.61,1);
    const calm = act('idle','breathe','carry');
    const air = def.lift !== undefined;
    const flight = (at) => clamp((at-0.34)/0.34);
    const lift = at => air ? 4*def.lift*flight(at)*(1-flight(at)) : 0;
    const dy = lift(t);
    const push = air ? raise(t,0.17,0.49) : 0;
    const reach = air ? raise(t,0.42,0.80) : 0;
    const drive = air ? raise(t,0.20,0.56) : 0;
    const land = air ? raise(t,0.64,0.94) : 0;
    const impact = land + act('land','stop')*raise(t,0.00,0.54);
    const prepare = air ? raise(t,0,0.34) : act('start')*raise(t,0,0.95);
    const jumpSize = air ? Math.min(1,0.55+def.lift/450) : 1;
    const turn = act('turn','carryTurn');
    const bounce = turn*raise(t,0.22,0.78)*63;
    const twist = turn*pulse(t,0.04,0.28,0.72,0.96);
    const crouch = act('rest','sit')*pulse(t,0,0.25,0.76,1);
    const down = act('collect','place','inspect')*pulse(t,0.045,0.46,0.59,0.96);
    const deep = down*(act('inspect')?0.81:1);
    const snoop = act('sniff')*peak;
    const study = act('think')*peak;
    const curious = act('curious')*peak;
    const listen = act('listen')*peak;
    const lean = act('lean','reassure','offer','sag')*peak;
    const point = act('point','interact','brace')*pulse(t,0,0.41,0.69,1);
    const brace = point*act('brace');
    const brake = act('stop')*raise(t,0.04,0.82);
    const sag = act('sag')*peak;
    const look = act('lookAhead')*peak, back = act('lookBack')*peak;
    const worry = act('concern')*peak;
    const smile = act('happy','reassure','farewell')*raise(t,0.08,0.95);
    const delight = act('celebrate')*pulse(t,0.2,0.36,0.68,0.9);
    const startle = act('surprise')*pulse(t,0,0.19,0.5,0.91);
    const nod = (act('nod','reassure','farewell','settle')+act('talk')*0.46)*
      (raise(t,0.08,0.5)+0.6*raise(t,0.49,0.95));
    const breathe = calm ? (1-Math.cos(Math.PI*2*t*(name==='idle'?2:1)))*0.5 :
      0.35*raise(t,0,1);
    const still = act('rest')*crouch;
    const beat = (cycles,offset=0) => wave(t*cycles+offset)*raise(t,0,1);
    const voice = act('talk')*beat(4.5);
    const compress = (prepare+impact)*jumpSize;
    const hold = act('carry','carryHop','carryTurn','sag') + act('collect')*step(t,0.59,0.96)
      + act('place','offer')*(1-step(t,0.06,0.46));
    p.rx = air ? flight(t)*def.travel : 0;
    p.contact = (air && t>=0.34 && t<0.68) || bounce>0 ? 0 :
      air && t>=0.20 && t<0.34 ? 1 : air && t>=0.68 && t<0.84 ? 2 : point>0 ? 1 : 3;

    // Pelvis and spine. The forequarters compress ahead of the haunches.
    const pelvis = add(adult?[385,920]:[377,918],[
      -34*prepare+61*push-23*reach+36*impact+42*deep-26*brake-30*startle-19*back,
      -dy-bounce+23*compress-48*push+19*crouch+12*deep-7*breathe-17*startle
    ]);
    const pitch = 4*compress-7*push+6*reach+16*deep+3*lean+3*crouch
      -2*breathe-3*point-4*startle-2*listen+4*study+1.8*nod-2*curious+4*snoop;
    const sx = 1+0.039*drive+0.028*deep-0.047*twist;
    const sy = 1-0.085*compress-0.04*drive-0.06*crouch-0.068*deep+0.013*breathe;
    const spine = bind(pelvis,(adult?904:824)*sx,(adult?516:470)*sy,0.247,0.604,pitch);
    const tailRoot = add(spine(0.055,0.68),[6,-6]);
    p.draw('tail','tail',bind(tailRoot,adult?262:229,adult?268:235,0.77,0.44,
      24*impact-31*push+13*beat(3)*act('happy','sniff')+5*breathe));
    p.draw('spine','spine',spine);
    p.point('back',spine(0.365,0.38));

    // The hock rolls about the toe until push-off. The other contact lands
    // first. Root translation occurs only between those two contact windows.
    const fold = air ? raise(t,0.5,0.84) : 0;
    const hock = [adult?630:604,1195];
    const trail = air ? pulse(t,0.34,0.49,0.51,0.84) : 0;
    const toe = add(hock,[-184*trail+85*fold,-dy-bounce-85*fold-9*trail]);
    const heel = air ? pulse(t,0.20,0.38,0.5,0.83) : 0;
    const roll = 31*heel - 7*fold;
    const paw = bind(toe,adult?473:426,adult?124:118,0.87,0.966,roll);
    const ankle = paw(0.21,0.32);
    const thighPivot = add(lerp(pelvis,ankle,0.27),[24, -27+27*compress+13*deep]);
    p.draw('farFoot','foot',bind(add(toe,[58,-24]),adult?448:400,111,0.87,0.966,roll+2*fold));
    p.draw('thigh','thigh',bind(thighPivot,adult?462:414,(adult?421:397)*(1-0.05*compress),
      0.49,0.51, -13*heel+6*fold+6*crouch));
    p.draw('foot','foot',paw);
    p.point('hind',toe);

    // A bent supporting arm has two pins. When indicating, the far arm
    // remains the weight bearer. Never lengthen an airborne paw with the leg.
    const armW = adult?319:283, armH = adult?385:350;
    const shoulder = add(spine(0.703,0.59),[-60*deep-37*compress,7-32*deep]);
    const elbow = [shoulder[0], Math.min(shoulder[1],985-dy-bounce)];
    const foreUp = air ? pulse(t,0.20,0.35,0.44,0.68) : 0;
    const foreBase = add([adult?900:862,1197],[
      52*foreUp+84*reach*(1-step(t,0.56,0.68)), -dy-bounce-122*foreUp
    ]);
    const far = add(foreBase,[88+3*reach,-23]);
    const extended = add(elbow,rotate([258,51],act('interact')?18:act('brace')?-32:-12));
    const fore = lerp(foreBase,extended,point);
    p.draw('farArm','arm',limb(add(elbow,[97,-21]),far,armW*0.94,armH*0.94,0.36,0.24,0.73,0.99,12*foreUp));
    p.draw('arm','arm',limb(elbow,fore,armW,armH,0.36,0.24,0.73,0.99,16*foreUp-47*point));
    p.point('fore',fore);

    const noseBeat = act('sniff','curious','inspect')*beat(4);
    const headAngle = -6*push+7*reach+4*impact + 25*deep+7*snoop-8*curious+2.3*noseBeat
      +12*study-8*listen-9*look-12*back+11*worry-8*smile-6*delight-12*startle
      +10*nod+voice*2+6*lean+7*still+3*sag+5*twist-4*hold+2*brake;
    const neck = add(spine(0.793,0.15),[
      12+82*deep+43*snoop+32*curious+34*lean-61*back-24*startle-43*twist+24*hold,
      (adult?-29:-15)+102.5*deep+62*crouch+36*compress+21*worry+34*lean+13*nod+
        8*noseBeat+38*study-17*smile-22*listen-31*startle-8*breathe-14*hold
    ]);
    const head = bind(neck,adult?475:521,adult?345:436,0.34,0.71,headAngle);

    // Independent ear roots follow the skull. Tip rotation lags the launch
    // and reverses after impact. The swept ear pivots outward to listen.
    const twitch = act('ears','listen')*(raise(t,0.03,0.38)-0.65*raise(t,0.42,0.69))+
      act('idle')*0.45*raise(t,0.68,0.79);
    const lag = air ? 0.12*(lift(t-0.10)-dy)-13*push+16*impact : 0;
    const farAngle = 3+headAngle*0.6 -10*compress+lag-28*twitch+8*listen
      -18*study-26*worry-39*still-16*sag+9*startle-21*drive+2*breathe-12*deep;
    const nearAngle = headAngle*0.47+lag*0.6+18*twitch+26*listen-24*worry
      -17*compress-27*still+15*curious+25*startle+4*twist-12*drive+2.8*breathe;
    const ear = bind(head(0.378,0.207),adult?195:218,adult?441:470,0.49,0.92,farAngle);
    const swept = bind(head(0.217,0.397),adult?466:484,adult?277:297,0.90,0.84,nearAngle);
    p.draw('ear','ear',skin(ear,[[0.49,0.68,lag*0.45+9*twitch-5*nod,(_,v)=>step(1-v,0.22,0.82)]]));
    p.draw('swept','swept',skin(swept,[[0.68,0.58,lag*0.55-8*twitch+5*nod,(u)=>step(1-u,0.21,0.85)]]));

    const isBlink = blink(t,seconds,({idle:1.04,blink:0.20,listen:0.18,think:0.84,
      rest:0.6,reassure:1.33,farewell:1.68,settle:0.31})[name]??-1)
      || (name==='idle'?blink(t,seconds,3.94):'');
    const happy = smile>0.55 || delight>0.5;
    const speak = act('talk') && t>0.04 && t<0.94;
    const syllable = speak && wave(t*6 + 0.16*wave(t*2)) > -0.25;
    p.head(head,{
      eyes:isBlink || (still>0.66?'Shut':happy?'Joy':worry>0.34?'Worried':startle>0.47?'Wide':''),
      lip:syllable?(voice>0?'Joy':'Wide'):happy && !adult?'Joy':worry>0.34?'Worried':startle>0.47?'Wide':'',
      gaze:look-back-study*0.68
    });
    p.point('grip',head(0.782,0.696));
    p.point('tip',head(0.841,0.563));
    p.shadow = [-48+28*lean,rig.shadow*(1-0.17*twist-0.10*drive+0.04*impact),dy+bounce];
    if (turn) p.turn(t,bounce);
    return p;
  }
  return {rig,pose};
}

module.exports = rabbit;
