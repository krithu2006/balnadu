'use strict';

const {Pose,add,bind,rotate,skin,radians,step,raise,clamp,mix,wave,shot,loop,cue} =
  require('./pose.cjs');

// A single painted pair, projected bilaterally about the thorax. Use the
// identical veins, spots and leading edges on each side of the hinge.
function wings({pivot,yaw,camera,pitch,roll,incidence,lag}) {
  const heading=radians(yaw), incline=radians(camera);
  const sinH=Math.sin(heading),cosH=Math.cos(heading);
  const sinC=Math.sin(incline),cosC=Math.cos(incline);
  function wing(far,fore){
    const side=far?1:-1;
    return (u,v) => {
      const radius=(u-(fore?0.012:0.047))*(fore?648:500);
      const along=fore?(0.956-v)*455-0.26*radius+12:(0.051-v)*444-0.25*radius+21;
      const feather=step(u,0.08,1)*(fore?1:0.86);
      const theta=radians(incidence+side*roll-lag*(feather+(fore?0:0.21)));
      const cross=side*radius*Math.cos(theta);
      const elevation=radius*Math.sin(theta);
      const depth=sinH*along-cosH*cross;
      const x=cosH*along+sinH*cross;
      const y=sinC*depth-cosC*elevation;
      return add(pivot,rotate([x,y],pitch));
    };
  }
  return wing;
}

module.exports = function chikki(){
  const rig={
    id:'chikki',x:0,y:0,height:1080,width:1330,scale:0.56,shadow:720,
    slots:[
      ['farHind',4,3,0.89],['farFore',5,4,0.89],
      ['hind',4,3],['fore',5,4],['body',8,4]
    ],
    clips:{
      idle:loop(3),wings:shot(1.57),hover:shot(2.06),fly:shot(1.27,{travel:1210}),
      turn:shot(0.9,{cues:[cue('face',0.50)]}),
      ascend:shot(1.26,{travel:470,vertical:-335}),
      descend:shot(1.34,{travel:470,vertical:335}),
      land:shot(1.41,{to:'perched',cues:[cue('touchDown',0.76)]}),
      rest:loop(3.5,'perched'),
      rise:shot(1.27,{from:'perched',to:'normal',cues:[cue('liftOff',0.23)]}),
      guide:shot(2.15,{travel:1520,cues:[cue('guide',0.56)]}),
      react:shot(1.32),wait:shot(1.83),depart:shot(1.8,{travel:1820,vertical:-220}),
      farewell:shot(1.9)
    }
  };

  function pose(name,t,def) {
    const p=new Pose(rig);
    const act=(...names)=>names.includes(name)?1:0;
    const arch=raise(t,0,1);
    const idle=act('idle'),wait=act('wait');
    const approach=act('land')*step(t,0.03,0.76);
    const perched=act('rest')+approach+act('rise')*(1-step(t,0.23,0.88));
    const air=1-perched;
    const folded=act('rest')+act('land')*step(t,0.68,0.97)+act('rise')*(1-step(t,0.04,0.28));
    const turn=act('turn')*step(0.5-Math.abs(t-0.5),0.04,0.5);
    const guide=act('guide','farewell')*arch;
    const react=act('react')*raise(t,0.15,0.80);
    const move=step(t,0.02,0.98);
    const travel=def.travel||0;
    const beats=Math.round(def.seconds*(name==='wings'?3.2:4.4));
    const cycles=t*beats + 0.09*wave(t*2)*arch;
    const swing=wave(cycles);
    const frequency=wave(cycles-0.18);
    const flutter=wave(t*2);
    const drift=idle*wave(t)+wait*wave(t)*arch;
    const poise=act('ascend')-act('descend');
    const yaw=mix(23+5*drift-6*arch*act('fly')+11*guide,90,turn);
    const camera=10+3*guide+32*turn+2*drift;
    const pitch=(2.8*swing+4*drift-6*react+2*arch*act('fly')-9*poise*arch)*air*(1-turn);
    const incidence=mix(60+19*swing+2*react,80+2*arch+3*flutter*arch,folded)*(1-0.62*turn);
    const rise=air*(402+24*drift+31*arch*flutter+114*react+84*guide+
      11*(frequency+Math.sin(2*Math.PI*0.18))+53*turn);
    const centre=[
      air*(25*drift-46*react+53*guide*wave(t*2)), -129-rise
    ];
    const bank=air*(4.5*guide*wave(t)+5*react+3*drift+6*turn*wave(t));
    const project=wings({
      pivot:centre,yaw,camera,pitch,roll:bank,incidence,
      // Crossing the line of sight is a rigid hinge moment. Differential
      // flex at grazing incidence would turn just part of a wing inside out.
      lag:air*(3.4*frequency+0.9*drift)*(1-step(turn,0.02,0.2))
    });
    p.draw('farHind','hindwing',project(true,false));
    p.draw('farFore','forewing',project(true,true));
    p.draw('hind','hindwing',project(false,false));
    p.draw('fore','forewing',project(false,true));

    const quarter=yaw>49 && yaw<=74, front=yaw>74;
    const root=front?bind(centre,283,347,0.508,0.645):
      quarter?bind(centre,424,353,0.507,0.582,pitch*0.64):
      bind(centre,621,343,0.552,0.627,pitch);
    const body=skin(root,[
      [0.38,0.67,air*(3.4*flutter+2.6*swing-5*react)*(1-turn),(u)=>step(1-u,0.5,0.96)],
      [0.722,0.35,5*react+4*guide+2*wave(t*3),(_,v)=>step(1-v,0.63,0.94)]
    ]);
    p.draw('body',front?'front':quarter?'quarter':'thorax',body);
    const eye=body(front?0.635:quarter?0.588:0.717,front?0.54:quarter?0.514:0.503);
    p.point('eye',eye);
    p.point('grip',eye);
    p.point('back',centre);
    p.point('hind',body(0.41,0.985));
    p.point('fore',body(0.68,0.981));
    p.point('tip',body(0.922,0.069));
    p.contact=air<1e-5?3:0;
    p.rx=travel*move;
    p.ry=(def.vertical||0)*move;
    p.shadow=[-39,rig.shadow*(1-0.25*folded),rise];
    return p;
  }
  return {rig,pose};
};
module.exports.wings=wings;
