// 두껍이 모델 생성기: npm i isosurface 후  node toad-gen.js ../chars/toad.js
// 두껍이 조각: 부드러운 거리장(SDF)으로 몸 부위를 빚고 surface nets로 메시화 → 부위별(관절 기준) 데이터
const {surfaceNets}=require('isosurface');const fs=require('fs');
const len=(x,y,z)=>Math.hypot(x,y,z);
const smin=(a,b,k)=>{const h=Math.max(k-Math.abs(a-b),0)/k;return Math.min(a,b)-h*h*k*.25;};
const smax=(a,b,k)=>-smin(-a,-b,k);
const ell=(p,c,r)=>{const x=(p[0]-c[0])/r[0],y=(p[1]-c[1])/r[1],z=(p[2]-c[2])/r[2];const k0=len(x,y,z),k1=len(x/r[0],y/r[1],z/r[2]);return k0*(k0-1)/(k1||1e-6);};
const sph=(p,c,r)=>len(p[0]-c[0],p[1]-c[1],p[2]-c[2])-r;
const cap=(p,a,b,r)=>{const pa=[p[0]-a[0],p[1]-a[1],p[2]-a[2]],ba=[b[0]-a[0],b[1]-a[1],b[2]-a[2]];const h=Math.max(0,Math.min(1,(pa[0]*ba[0]+pa[1]*ba[1]+pa[2]*ba[2])/(ba[0]**2+ba[1]**2+ba[2]**2)));return len(pa[0]-ba[0]*h,pa[1]-ba[1]*h,pa[2]-ba[2]*h)-r;};
// 팔레트: 0 피부 1 진한 점 2 배 3 볼 4 입 5 조끼 6 반사띠 7 벨트 8 발바닥 9 조끼 테두리
// ---- 몸통 (원점 = 엉덩이 관절, 발바닥 y=0 기준 몸 좌표에서 y-.3)
const torso=p=>smin(ell(p,[0,.44,0],[.43,.4,.37]),ell(p,[0,.29,.01],[.43,.27,.37]),.12);
const body=p=>torso(p);
const bodyCol=p=>{const [x,y,z]=p;if(z>.12&&ell(p,[0,.36,.22],[.3,.29,.22])<0)return 2;return 0;};
// 조끼: 몸통 바깥 얇은 껍질, 앞섶 트임(V), 팔구멍은 위쪽 컷으로
const vest=p=>{const d=torso(p);let s=Math.abs(d-.03)-.022;s=smax(s,Math.max(.31-p[1],p[1]-.66),.01);
  const open=(p[2]>0)?(.1+Math.max(0,p[1]-.4)*.55)-Math.abs(p[0]):-1;s=smax(s,open,.012);return s;};
const vestCol=p=>{const y=p[1];if(y>.415&&y<.455)return 6;if(y<.335||y>.635)return 9;return 5;};
const belt=p=>{const d=torso(p);let s=Math.abs(d-.035)-.02;return smax(s,Math.abs(p[1]-.27)-.035,.01);};
// ---- 머리 (원점 = 목 관절 y=.8)
const mouthPts=[];for(let k=0;k<=16;k++){const u=k/16*2-1,x=u*.2;mouthPts.push([x,.86+.055*u*u,0]);}
const headRaw=p=>{let d=smin(ell(p,[0,.95,0],[.5,.29,.41]),ell(p,[0,.85,.04],[.46,.2,.38]),.12);
  for(const sx of[-1,1])d=smin(d,sph(p,[sx*.22,1.11,.05],.15),.08);return d;};
// 입: 앞면에 투영한 곡선 홈
const front=(p)=>{let best=1e9;for(let k=0;k<mouthPts.length-1;k++){const a=mouthPts[k],b=mouthPts[k+1];const zs=surfZ(a[0],a[1]),ze=surfZ(b[0],b[1]);const d=cap(p,[a[0],a[1],zs],[b[0],b[1],ze],.009);if(d<best)best=d;}return best;};
const zc={};function surfZ(x,y){const k=x.toFixed(3)+","+y.toFixed(3);if(zc[k]!=null)return zc[k];let lo=0,hi=.6;for(let i=0;i<30;i++){const m=(lo+hi)/2;if(headRaw([x,y,m])<0)lo=m;else hi=m;}return zc[k]=lo;}
const head=p=>{let d=headRaw(p);for(const sx of[-1,1])d=smax(d,-sph(p,[sx*.06,.95,surfZ(sx*.06,.95)],.016),.006);return d;};
const SPOTS=[[-.24,1.03,-.25],[.3,1.0,-.2],[.05,1.08,-.3],[-.4,.92,-.1],[.42,.9,-.05],[.15,.99,-.36],[-.12,1.05,-.33]];
const headCol=p=>{for(const sx of[-1,1])if(len(p[0]-sx*.3,p[1]-.9,p[2]-.3)<.07&&p[2]>.15)return 3;for(const s of SPOTS)if(sph(p,s,.045)<.03)return 1;if(p[1]<.83&&p[2]>.05)return 2;return 0;};
// ---- 팔: 위팔(어깨 원점), 아래팔+손(팔꿈치 원점)
const upper=p=>cap(p,[0,0,0],[0,-.17,0],.068);
const lower=p=>{let d=cap(p,[0,0,0],[0,-.14,0],.06);d=smin(d,ell(p,[0,-.21,0],[.075,.065,.05]),.05);
  for(const a of[-.55,0,.55]){const tip=[Math.sin(a)*.1,-.21-Math.cos(a)*.1,.0];d=smin(d,cap(p,[Math.sin(a)*.03,-.23,0],tip,.022),.025);d=smin(d,sph(p,tip,.032),.02);}return d;};
// ---- 다리: 허벅지(엉덩이 원점), 발(발목 원점)
const thigh=p=>smin(ell(p,[0,-.04,.02],[.12,.1,.12]),cap(p,[0,-.02,.02],[0,-.14,.04],.075),.06);
const foot=p=>{let d=ell(p,[0,-.035,.07],[.12,.04,.15]);for(const a of[-.6,0,.6]){const tip=[Math.sin(a)*.2,-.04,.07+Math.cos(a)*.2];d=smin(d,cap(p,[0,-.04,.1],tip,.03),.05);d=smin(d,ell(p,tip,[.04,.03,.04]),.02);}return smax(d,-p[1]-.075,.01);};
const footCol=p=>p[1]<-.065?8:0;
// ---- 메시화
function mesh(f,col,lo,hi,res){const dims=[0,1,2].map(i=>Math.ceil((hi[i]-lo[i])*res));const m=surfaceNets(dims,(x,y,z)=>f([x,y,z]),[lo,hi]);
  const P=m.positions,I=[];for(const c of m.cells){if(c.length===4){I.push(c[0],c[1],c[2],c[0],c[2],c[3]);}else I.push(...c);}
  const N=P.map(p=>{const e=1e-3,g=[0,1,2].map(i=>{const a=p.slice(),b=p.slice();a[i]+=e;b[i]-=e;return f(a)-f(b);});const l=Math.hypot(...g)||1;return g.map(v=>v/l);});
  // surface nets 면 방향을 법선과 맞춤
  let flip=0,tot=0;for(let k=0;k<I.length;k+=3){const a=P[I[k]],b=P[I[k+1]],c=P[I[k+2]];const u=[b[0]-a[0],b[1]-a[1],b[2]-a[2]],v=[c[0]-a[0],c[1]-a[1],c[2]-a[2]];const n=[u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0]];const d=n[0]*N[I[k]][0]+n[1]*N[I[k]][1]+n[2]*N[I[k]][2];tot++;if(d<0)flip++;}
  if(flip>tot/2)for(let k=0;k<I.length;k+=3){const t=I[k+1];I[k+1]=I[k+2];I[k+2]=t;}
  const C=P.map(p=>col?col(p):0);
  const b64=a=>Buffer.from(a.buffer).toString('base64');
  return {p:b64(new Int16Array(P.flat().map(v=>Math.round(v*16000)))),n:b64(new Int8Array(N.flat().map(v=>Math.round(v*127)))),c:b64(new Uint8Array(C)),i:b64(P.length>65535?new Uint32Array(I):new Uint16Array(I)),big:P.length>65535?1:0,nv:P.length};}
// 각 부위를 관절 원점 좌표로 옮겨서 메시화
const off=(f,o)=>p=>f([p[0]+o[0],p[1]+o[1],p[2]+o[2]]);
const R=58;
const parts={
  body:mesh(off(body,[0,.3,0]),off(bodyCol,[0,.3,0]),[-.5,-.32,-.45],[.5,.6,.45],R),
  vest:mesh(off(vest,[0,.3,0]),off(vestCol,[0,.3,0]),[-.52,-.02,-.47],[.52,.4,.47],R*1.1),
  belt:mesh(off(belt,[0,.3,0]),()=>7,[-.52,-.1,-.47],[.52,.02,.47],R),
  head:mesh(off(head,[0,.8,0]),off(headCol,[0,.8,0]),[-.56,-.22,-.46],[.56,.52,.5],R*1.2),
  upper:mesh(upper,null,[-.08,-.26,-.08],[.08,.08,.08],R*1.6),
  lower:mesh(lower,null,[-.16,-.35,-.08],[.16,.08,.08],R*1.6),
  thigh:mesh(thigh,null,[-.14,-.24,-.12],[.14,.08,.16],R*1.4),
  foot:mesh(foot,footCol,[-.26,-.09,-.1],[.26,.02,.32],R*1.4)};
for(const k in parts)console.error(k,parts[k].nv);
parts.mouth=mouthPts.map(([x,y])=>[x,y-.8,surfZ(x,y)+.004].map(v=>+v.toFixed(4)));
fs.writeFileSync(process.argv[2],"// 두껍이 3D 모델 (부드러운 조각 메시, 부위별 관절 기준). gen.js로 생성\nwindow.TOAD_MODEL="+JSON.stringify(parts)+";\n");
