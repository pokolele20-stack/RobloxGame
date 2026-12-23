// Небо каждого мира: цвета снизу вверх, светило { азимут, высота, размер, цвет }, звёзды, облака, сияние, туманность.
import * as T from 'three';
const W = {
  snow:    { sky: ['bfe6ff', '6fb4f2', '2c62c4', '141f6e'], fog: 'a9d8fb', sun: [-.62, .42, .07, 'f4fbff'], light: 'dbeaff', amb: '5f8fe0', stars: .8, cloud: ['ffffff', .28], aurora: ['5dffd0', '9a7bff', .95] },
  pine:    { sky: ['fff3c4', 'a9e8c0', '46b5c4', '1c6fb0'], fog: 'cdf2c0', sun: [-.66, .26, .1, 'fff6cf'], light: 'fff0b8', amb: '4fae93', stars: 0, cloud: ['fffbe6', .6], shaft: 1 },
  crystal: { sky: ['ffc4ee', 'b884ff', '5c34cf', '22115f'], fog: 'd9a4ff', sun: [.64, .38, .08, 'fff0ff'], light: 'ffd9fb', amb: '6a49dd', stars: .9, cloud: ['ff9be8', .4], aurora: ['ff8ef0', '7ad8ff', .6] },
  desert:  { sky: ['ffe08a', 'ff9d4d', 'e2517a', '51256f'], fog: 'ffb865', sun: [-.58, .13, .15, 'fff2b0'], light: 'ffdf9a', amb: 'c2556d', stars: .35, cloud: ['ffcf8c', .5] },
  candy:   { sky: ['fff0dc', 'ffc0dc', 'ea8ce8', '8f74ec'], fog: 'ffd3e6', sun: [.62, .4, .08, 'fffbe8'], light: 'fff4ea', amb: 'cf7fdc', stars: 0, cloud: ['ffffff', .95] },
  lava:    { sky: ['ff9a3c', 'd4381f', '641426', '1d0a1e'], fog: 'd84a22', sun: [.6, .12, .14, 'ffd27a'], light: 'ffae62', amb: '7a2234', stars: 0, cloud: ['31121f', .85] },
  shroom:  { sky: ['7af0d6', '2aa3b0', '1b4a8c', '10164a'], fog: '3fb6b4', sun: [.6, .4, .1, 'e8fff6'], light: 'c8fff0', amb: '2a6fa8', stars: 1, cloud: ['7af5e0', .3], aurora: ['36f2c0', '6a7bff', .5] },
  space:   { sky: ['b06bff', '5b2fb8', '24125e', '0a0628'], fog: '7d4fe0', sun: [-.6, .36, .13, 'ffc6f4'], light: 'e2d2ff', amb: '5a3fc0', stars: 1.6, cloud: ['ff6bf2', .35], neb: 1, ring: 1 },
};
const frag = `varying vec3 d;uniform vec3 a,b,c,e,sc,lc,a1,a2,f;uniform vec4 s;uniform float st,cl,au,nb,rg,sh;
float h(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float n(vec2 p){vec2 i=floor(p),q=fract(p);q=q*q*(3.-2.*q);return mix(mix(h(i),h(i+vec2(1,0)),q.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),q.x),q.y);}
float fb(vec2 p){float v=0.,k=.5;for(int i=0;i<5;i++){v+=k*n(p);p=p*2.03+7.1;k*=.5;}return v;}
void main(){vec3 v=normalize(d);float y=v.y/length(v.xz),x=atan(v.x,-v.z);
 vec3 o=mix(a,b,smoothstep(.0,.26,y));o=mix(o,c,smoothstep(.2,.55,y));o=mix(o,e,smoothstep(.5,1.,y));
 // туманность
 if(nb>0.){float q=fb(vec2(x*2.2+3.,y*2.6)),w=fb(vec2(x*3.1-q*2.,y*3.4+q*2.));o+=vec3(.55,.16,.75)*pow(w,2.2)*1.3*smoothstep(.05,.4,y)+vec3(.1,.45,.8)*pow(q,3.)*1.6*smoothstep(.1,.6,y);}
 // звёзды: мелкие и редкие крупные с лучами
 for(int k=0;k<2;k++){float z=k==0?46.:15.;vec2 p=vec2(x,y)*z,i=floor(p),q=fract(p)-.5;float r=h(i+float(k)*9.);vec2 j=(vec2(h(i+3.),h(i+5.))-.5)*.7;q-=j;float m=k==0?smoothstep(.09,.0,length(q))*step(.62,r)*.8:(smoothstep(.055,.0,length(q))+.55*smoothstep(.012,.0,abs(q.x))*smoothstep(.2,.0,abs(q.y))+.55*smoothstep(.012,.0,abs(q.y))*smoothstep(.2,.0,abs(q.x)))*step(.7,r);o+=vec3(1.,.97,.92)*m*st*smoothstep(.12,.5,y);}
 // северное сияние: складки занавеса
 if(au>0.){for(int k=0;k<3;k++){float g=float(k),w=.44+g*.15+.09*sin(x*2.6+g*2.1)+.05*sin(x*6.3+g*4.);float t=y-w;float m=smoothstep(-.09,.05,t)*exp(-max(t,0.)*(7.-g))*(.55+.45*n(vec2(x*26.+g*9.,1.)))*(.45+.55*n(vec2(x*5.+g*3.,2.)));o+=mix(a1,a2,clamp(t*4.+g*.25,0.,1.))*m*au*(.8-g*.18);}}
 // светило с ореолом
 vec2 u=vec2(x-s.x,y-s.y);float r=length(u);o+=sc*(.5*exp(-r*7.)+.3*exp(-r*2.6));
 if(sh>0.){float t=atan(u.x,-u.y);o+=sc*.2*smoothstep(.45,.8,n(vec2(t*13.,3.)))*exp(-r*1.7)*smoothstep(.05,.2,r);}
 float disc=smoothstep(s.z,s.z-.004,r);vec3 dc=mix(sc,sc*vec3(.8,.84,.95),smoothstep(.45,.62,fb(u*16.+4.))*.6*step(.3,st));o=mix(o,dc,disc);
 if(rg>0.){vec2 w=mat2(.93,.36,-.36,.93)*u;w.y*=4.2;float l=length(w);float ring=smoothstep(.17,.18,l)*smoothstep(.27,.26,l)*(.6+.4*sin(l*230.));o=mix(o,vec3(1.,.86,.98),ring*.75*(1.-disc*step(0.,w.y)));}
 // облака грядами, снизу подсвечены
 if(cl>0.){float q=fb(vec2(x*2.6,y*7.)+vec2(0.,fb(vec2(x*3.,y*5.))*1.4)),m=smoothstep(.5,.72,q)*smoothstep(.04,.2,y)*smoothstep(.95,.4,y);float up=fb(vec2(x*2.6,y*7.+.35)+vec2(0.,1.));o=mix(o,mix(lc,mix(lc,b,.55),smoothstep(.35,.7,up)),m*cl);}
 o=mix(f,o,smoothstep(-.02,.13,y));
 gl_FragColor=vec4(o,1.);}`;
window.pano = (d, id) => {
  const w = W[id], C = h => new T.Color('#' + h).convertLinearToSRGB(), L = h => new T.Color('#' + h);
  const s = new T.Scene(), Y0 = -.12, H = 1024, N = 128, w0 = 2048 / N, ARC = Math.PI * 2 / 3, P = 2048 / ARC;
  for (const p of d.parts) { const o = window.piece(...p); if (!o) continue; o.castShadow = false; s.add(o); }
  // Дальние слои тонут в дымке, свои цвета у ближних.
  s.fog = new T.Fog('#' + w.fog, 20, 480);
  s.add(new T.HemisphereLight('#' + w.light, '#' + w.amb, 1.5)); const l = new T.DirectionalLight('#' + w.light, 2.6); l.position.set(Math.sin(w.sun[0]) * 100, 70, -30); s.add(l); const k = new T.DirectionalLight('#' + w.light, .9); k.position.set(-Math.sin(w.sun[0]) * 60, 40, 100); s.add(k);
  const g = new T.Mesh(new T.CircleGeometry(900, 60).rotateX(-Math.PI / 2), new T.MeshStandardMaterial({ color: L(w.fog), roughness: 1 })); s.add(g);
  const sky = new T.Scene(), u = { a: C(w.sky[0]), b: C(w.sky[1]), c: C(w.sky[2]), e: C(w.sky[3]), f: C(w.fog), sc: C(w.sun[3]), lc: C(w.cloud[0]), a1: C(w.aurora?.[0] || '000000'), a2: C(w.aurora?.[1] || '000000'), s: new T.Vector4(w.sun[0], w.sun[1], w.sun[2], 0), st: w.stars, cl: w.cloud[1], au: w.aurora?.[2] || 0, nb: w.neb || 0, rg: w.ring || 0, sh: w.shaft || 0 };
  const dome = new T.Mesh(new T.SphereGeometry(900, 64, 48), new T.ShaderMaterial({ side: T.BackSide, depthWrite: false, fog: false, uniforms: Object.fromEntries(Object.entries(u).map(([k, v]) => [k, { value: v }])), vertexShader: 'varying vec3 d;void main(){d=position;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}', fragmentShader: frag })); sky.add(dome);
  const R = new T.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true }); R.toneMapping = T.NoToneMapping; R.setPixelRatio(1); R.setSize(w0 * 2, H * 2); R.autoClear = false;
  const c = document.createElement('canvas'); c.width = 2048; c.height = H; const x = c.getContext('2d'); x.imageSmoothingQuality = 'high';
  // Узкие полосы по углу складываются в развёртку цилиндра.
  const n = .5, half = Math.tan(ARC / N / 2) * n;
  for (let i = 0; i < N; i++) {
    const cam = new T.PerspectiveCamera(); cam.projectionMatrix.makePerspective(-half, half, (Y0 + H / P) * n, Y0 * n, n, 2000); cam.projectionMatrixInverse.copy(cam.projectionMatrix).invert();
    cam.rotation.y = -((i + .5) / N - .5) * ARC; cam.updateMatrixWorld(); R.clear(); R.render(sky, cam); cam.position.y = 8; cam.updateMatrixWorld(); R.render(s, cam);
    x.drawImage(R.domElement, i * w0, 0, w0 + .5, H);
  }
  // Туман у земли: низ уходит в цвет пола.
  const m = x.createLinearGradient(0, H - (.12 + .09) * P, 0, H - .1 * P); m.addColorStop(0, '#' + w.fog + '00'); m.addColorStop(1, '#' + w.fog + 'ff'); x.fillStyle = m; x.fillRect(0, 0, 2048, H);
  const cut = q => { const e = document.createElement('canvas'); e.width = e.height = 1024; e.getContext('2d').drawImage(c, -q * 1024, 0); return e.toDataURL(); };
  return [cut(0), cut(1), c.toDataURL('image/jpeg', .9)];
};
