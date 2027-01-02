// Rough timing preview of Miss a Cup, Part 1: drawn stand-ins, narration as captions.
//   node docs/story/preview.js      (540x960, ends on the end screen; voiced if voice.py has run)
const fs = require("fs"), path = require("path"), cp = require("child_process");
const { chromium } = require("playwright");
const addEnd = require("../art/video/endcard.js");
const OUT = path.join(__dirname, "miss-a-cup-part1-preview.mp4"), FPS = 30;
const lines = [...fs.readFileSync(path.join(__dirname, "EP01-video-prompts.md"), "utf8").matchAll(/reference only\): "(.*)"/g)].map((m) => m[1]);
const voiceFile = path.join(__dirname, "narration.json");
const voice = fs.existsSync(voiceFile) ? JSON.parse(fs.readFileSync(voiceFile, "utf8")) : null;
const font = fs.readFileSync(path.join(__dirname, "../art/node_modules/@fontsource/lilita-one/files/lilita-one-latin-400-normal.woff2")).toString("base64");

const page = `<style>@font-face{font-family:L;src:url(data:font/woff2;base64,${font})}*{margin:0}body{width:540px;height:960px;overflow:hidden;font-family:L}</style><svg id="s" width="540" height="960" viewBox="0 0 540 960"></svg><script>
const WHO = {milo:["#56d3a0","#c8682a","#f3d2ae","Milo"],tubbs:["#ffd23f","#241a16","#9a6a48","Tubbs"],grant:["#6b35b5","#f0dfa0","#d9ab80","Grant"],wren:["#ff7a66","#e9e9f2","#c08e66","Wren"],pip:["#63c3ff","#3aa0e8","#f2c3a0","Pip"],red:["#e5484d","#3a2a20","#c08e66"],blue:["#3b82f6","#222","#f3d2ae"],green:["#35b36b","#5a3a20","#d9ab80"],orange:["#ff8a2a","#222","#9a6a48"]};
function face(f){const K="#1c1233",e=(x,d)=>d, eye=(x,y,rx,ry)=>'<ellipse cx="'+x+'" cy="'+y+'" rx="'+rx+'" ry="'+ry+'" fill="#fff" stroke="'+K+'" stroke-width="3"/><circle cx="'+x+'" cy="'+y+'" r="3.5" fill="'+K+'"/>';
const l=(d,w)=>'<path d="'+d+'" fill="none" stroke="'+K+'" stroke-width="'+(w||5)+'" stroke-linecap="round" stroke-linejoin="round"/>';
const happy=l("M-24 -128L-16 -138L-8 -128")+l("M8 -128L16 -138L24 -128"), dots='<circle cx="-16" cy="-132" r="6" fill="'+K+'"/><circle cx="16" cy="-132" r="6" fill="'+K+'"/>';
const big=eye(-16,-134,10,12)+eye(16,-134,10,12), brows=l("M-28 -154L-6 -144")+l("M28 -154L6 -144"), tear='<path d="M20 -122q8 12 0 16q-8 -4 0 -16" fill="#3aa0ff"/>';
return {F1:happy+l("M-12 -112q12 12 24 0"),F2:happy+'<path d="M-18 -116h36q-2 24 -18 24t-18 -24" fill="#b8263a" stroke="'+K+'" stroke-width="3"/>',
F4:big+brows+l("M-18 -106l6 -6 6 6 6 -6 6 6 6 -6 6 6",4)+l("M22 -170l12 12M34 -170l-12 12",4).replace(K,"#e5122e").replace(K,"#e5122e"),
F5:big+'<ellipse cx="0" cy="-104" rx="10" ry="15" fill="#b8263a" stroke="'+K+'" stroke-width="3"/>',F6:big+l("M-10 -108h20"),F7:dots+brows+l("M-10 -108h20"),
F8:dots+l("M-14 -106q5 -8 10 0t10 0t8 0",4),F9:dots+l("M-12 -104q12 -12 24 0")+tear,F10:'<circle cx="-16" cy="-132" r="9" fill="'+K+'"/><circle cx="16" cy="-132" r="9" fill="'+K+'"/><circle cx="-13" cy="-135" r="3" fill="#fff"/><circle cx="19" cy="-135" r="3" fill="#fff"/>'+l("M-12 -112q12 12 24 0")+tear,
F11:l("M-24 -134q8 8 16 0")+l("M8 -134q8 8 16 0")+l("M-10 -111q10 8 20 0")}[f];}
// a: angle of each arm in degrees, 0 hangs down, 90 straight out, 180 up
function guy(who,x,y,o){o=o||{};const [c,hair,skin,name]=WHO[who],s=(o.s||1)*(who==="grant"?1.25:who==="pip"?.7:1),K="#1c1233";
const arm=(side,a)=>'<g transform="translate('+side*34+' -82) rotate('+(-side*a)+')"><rect x="-10" y="-6" width="20" height="62" rx="9" fill="'+c+'" stroke="'+K+'" stroke-width="3"/><rect x="-10" y="44" width="20" height="18" rx="8" fill="'+skin+'" stroke="'+K+'" stroke-width="3"/></g>';
const leg=(side,dy)=>'<rect x="'+(side<0?-28:4)+'" y="'+(-24-dy)+'" width="24" height="46" rx="7" fill="'+c+'" stroke="'+K+'" stroke-width="3"/>';
const wide=who==="grant"?38:30, hairs={milo:'<path d="M-34 -150q4 -42 40 -34q38 4 24 34q-14 -18 -64 0" fill="'+hair+'"/>',tubbs:'<circle cx="0" cy="-172" r="30" fill="'+hair+'"/><rect x="-32" y="-156" width="64" height="7" fill="#fff"/>',grant:'<rect x="-30" y="-176" width="60" height="22" fill="'+hair+'"/>',wren:'<path d="M-36 -130q-4 -48 36 -48t36 48l-10 -22h-52z" fill="'+hair+'"/><rect x="-46" y="-140" width="13" height="90" rx="6" fill="'+hair+'"/><rect x="33" y="-140" width="13" height="90" rx="6" fill="'+hair+'"/><ellipse cx="0" cy="-176" rx="20" ry="9" fill="#ffc83d"/>',pip:'<path d="M-34 -148q6 -34 34 -30q4 -20 18 -10q20 8 16 40q-20 -22 -68 0" fill="'+hair+'"/>'}[who]||'<rect x="-32" y="-170" width="64" height="20" rx="8" fill="'+hair+'"/>';
return '<g transform="translate('+x+' '+y+') scale('+s+') rotate('+(o.rot||0)+' 0 -60)">'+leg(-1,o.kl||0)+leg(1,o.kr||0)+'<rect x="-'+wide+'" y="-90" width="'+wide*2+'" height="70" rx="12" fill="'+c+'" stroke="'+K+'" stroke-width="3"/><circle cx="0" cy="-58" r="10" fill="#fff"/>'+'<rect x="-34" y="-164" width="68" height="70" rx="18" fill="'+skin+'" stroke="'+K+'" stroke-width="3"/>'+hairs+face(o.f||"F1")+arm(-1,o.al===undefined?14:o.al)+arm(1,o.ar===undefined?14:o.ar)+(name&&!o.quiet?'<text x="0" y="46" font-size="22" text-anchor="middle" fill="'+K+'" stroke="#fff" stroke-width="5" paint-order="stroke">'+name+'</text>':"")+'</g>';}
const rect=(x,y,w,h,c,r)=>'<rect x="'+x+'" y="'+y+'" width="'+w+'" height="'+h+'" rx="'+(r||6)+'" fill="'+c+'" stroke="#1c1233" stroke-width="3"/>';
const circ=(x,y,r,c)=>'<circle cx="'+x+'" cy="'+y+'" r="'+r+'" fill="'+c+'" stroke="#1c1233" stroke-width="3"/>';
const puff=(x,y,r)=>[[0,0,1],[-1,.2,.7],[1,.25,.75],[.2,-.7,.7]].map(([a,b,k])=>'<circle cx="'+(x+a*r)+'" cy="'+(y+b*r)+'" r="'+r*k+'" fill="#fff"/>').join("");
const star=(x,y,r,c)=>'<path transform="translate('+x+' '+y+') scale('+r/10+')" d="M0 -10L3 -3L10 -3L4 2L6 9L0 5L-6 9L-4 2L-10 -3L-3 -3Z" fill="'+(c||"#ffd23f")+'"/>';
const cup=(x,y,c,s)=>'<path transform="translate('+x+' '+y+') scale('+(s||1)+')" d="M-16 -36h32l-5 36h-22z" fill="'+(c||"#e5484d")+'" stroke="#1c1233" stroke-width="3"/>';
const table=(x,y)=>rect(x-110,y,220,26,"#2f9e68")+rect(x-96,y+26,14,60,"#d9a86a")+rect(x+82,y+26,14,60,"#d9a86a")+[-52,-18,16].map(d=>cup(x+d,y)).join("")+[-35,-1].map(d=>cup(x+d,y-28,null,.9)).join("");
const ball=(x,y,r)=>'<circle cx="'+x+'" cy="'+y+'" r="'+(r||18)*1.7+'" fill="#ffd23f" opacity=".3"/>'+circ(x,y,r||18,"#ffc83d");
const cannon=(x,y)=>'<g transform="rotate(-35 '+x+' '+y+')">'+rect(x-40,y-90,80,100,"#63c3ff",30)+'</g>'+circ(x-36,y+22,30,"#d9a86a")+circ(x+40,y+22,30,"#d9a86a")+circ(x+40,y-48,14,"#e5484d");
function sky(){return '<rect width="540" height="960" fill="#27408f"/>'+[60,160,270,390,480].map((x,i)=>circ(x,150+i%2*40,9,"#ffd23f")).join("");}
function square(){return sky()+[70,270,470].map(x=>rect(x-62,430,124,130,"#f4ecdd")+'<path d="M'+(x-76)+' 434L'+x+' 370L'+(x+76)+' 434Z" fill="#d9a86a" stroke="#1c1233" stroke-width="3"/>').join("")+puff(20,610,90)+puff(520,610,90)+'<rect y="590" width="540" height="370" fill="#f7f9ff"/><ellipse cx="270" cy="740" rx="230" ry="80" fill="#dfe5f5"/>';}
function tiny(tilt){return sky()+rect(0,700,110,14,"#d9a86a")+'<g transform="rotate('+tilt+' 290 720)">'+puff(200,760,80)+puff(380,765,75)+puff(290,780,110)+'<rect x="150" y="690" width="290" height="60" rx="30" fill="#f7f9ff"/></g>';}
const E=(u)=>u<0?0:u>1?1:u, O=(u)=>1-(1-E(u))**3, bob=(t)=>Math.sin(t*9)*4;
// [scene, seconds, draw(u 0..1, t seconds)]
window.SHOTS=[
[1,2,(u,t)=>square()+table(330,640)+guy("red",130,760+bob(t),{f:"F8",ar:O(u*3)*120})+circ(170+u*230,560-Math.sin(E(u*1.4)*3.1)*150+E(u*2-1.2)*300,13,"#fff")],
[1,2,(u,t)=>square()+cannon(360,720)+guy("red",360-(1-O(u*2))*150,690,{f:"F8",s:.85,al:150,ar:150,quiet:1})+cannon(360,740)+guy("grant",150+O(u*2)*40,780,{f:"F4",ar:100,al:40})+puff(150,450+bob(t),22)],
[1,2,(u,t)=>square()+cannon(270,720)+puff(330,610,30+u*60)+guy("red",290+u*120,640-O(u)*560,{f:"F5",rot:u*500,s:1-u*.6,al:130,ar:130})],
[2,2,(u,t)=>square()+rect(240,520+bob(t*3)*2,110,80,"#d9a86a")+circ(300,620+E(u*2-1)*180,7,"#c8682a")+guy("blue",290,780,{f:"F9",al:150,ar:150})],
[2,2.5,(u,t)=>{const i=Math.min(2,Math.floor(u*3));return square()+guy("green",270,800,{f:"F6",al:165,ar:165,s:1.4})+[circ(270,400,50,"#e5484d"),circ(270,400,50,"#3b82f6"),circ(270,400,55,"#8a5a3a")+circ(250,385,8,"#c8682a")][i]+star(340,350,22)}],
[2,2.5,(u,t)=>square()+rect(340,700,150,20,"#d9a86a")+rect(440,620,50,130,"#ffd23f")+guy("wren",190,800+bob(t),{f:"F1",ar:O(u*4)*95,s:1.3})],
[2,2,(u,t)=>square()+rect(380,620,60,150,"#ffd23f")+guy("milo",120+O(u)*110,800+bob(t),{f:"F11",al:60,ar:60,s:1.4})+[0,1,2].map(i=>'<text x="'+(120+i*120)+'" y="'+(520-((u+i*.3)%1)*150)+'" font-size="56" fill="#ff5c8a">\u2665</text>').join("")],
[3,1.5,(u,t)=>square()+guy("blue",80,720,{f:"F6"})+guy("orange",470,720,{f:"F6"})+guy("grant",270,740+O(u)*80,{f:"F4",s:1+O(u)*.8})+puff(120,420,24)+puff(430,420,24)],
[3,1.5,(u,t)=>square()+guy("green",270,800,{f:"F2",ar:O(u*4)*165,s:1.4})+circ(355,515,20,"#fff")+star(130,480,24)+star(430,430,30)],
[3,1.5,(u,t)=>square()+cannon(270,720)+puff(320,600,40+u*60)+guy("green",300+u*90,620-O(u)*560,{f:"F5",rot:u*500,s:1-u*.6,al:130,ar:130})],
[3,1,(u,t)=>square()+guy("orange",270,800,{f:"F2",al:150,ar:150,s:1.4})+circ(140,520,20,"#fff")+circ(400,520,20,"#fff")+star(270,420,28)],
[3,1.5,(u,t)=>square()+cannon(270,720)+puff(320,600,40+u*60)+guy("orange",240-u*90,620-O(u)*560,{f:"F5",rot:-u*500,s:1-u*.6,al:130,ar:130})],
[4,2,(u,t)=>square()+guy("milo",270,860+bob(t),{f:"F11",al:O(u*4)*-155,ar:O(u*4)*-155,s:2.1})],
[4,2,(u,t)=>square()+guy("milo",180,800,{f:"F6"})+guy("tubbs",560-O(u*3)*200,800+bob(t),{f:"F2",ar:105})],
[4,2.5,(u,t)=>square()+guy("milo",140,760,{f:"F6",al:45,ar:45})+guy("tubbs",400,760,{f:"F1",al:95})+'<path d="M'+(300-O(u*2)*90)+' 690h110q-8 50 -55 50t-55 -50" fill="#63c3ff" stroke="#1c1233" stroke-width="3"/>'+circ(355-O(u*2)*90,690,16,"#fff")],
[4,2.5,(u,t)=>square()+guy("milo",150,800,{f:"F5",al:165,ar:165,s:1.2})+guy("tubbs",380,800+bob(t),{f:"F1",ar:150+Math.sin(t*14)*12,s:1.2})+rect(330,540+Math.sin(t*14)*8,90,60,"#f4d79a")+'<text x="362" y="584" font-size="40" fill="#e5484d">X</text>'],
[5,2.5,(u,t)=>square()+puff(200+u*230,500-u*330,55)+guy("pip",200+u*230,500-u*330,{f:"F8",al:60,ar:60,s:1-u*.3})],
[5,2.5,(u,t)=>square()+puff(440,230,30)+guy("pip",440,230,{f:"F8",s:.45,quiet:1})+guy("wren",200,810,{f:"F9",al:O(u*3)*125,ar:O(u*3)*125,s:1.5})],
[5,2,(u,t)=>square()+rect(230,640,200,50,"#dfe5f5")+cup(330,640,"#fff",4)+ball(330,400+bob(t)*2,30)+star(250,340,20)+star(420,380,26)+guy("milo",110,940+Math.sin(u*12)*8,{f:"F7",s:1.8})],
[6,3,(u,t)=>tiny(Math.sin(t*3)*3)+table(300,610)+ball(299,560,14)+guy("milo",120,700+bob(t),{f:"F8"})+guy("tubbs",450,700-bob(t),{f:"F1"})],
[6,2.5,(u,t)=>tiny(0)+table(390,610)+guy("milo",180,850,{f:"F7",s:1.7,ar:O(u*4)*95,al:u>.6?95:14})],
[6,2.5,(u,t)=>tiny(0)+table(290,600)+ball(289,550,14)+guy("tubbs",270,880+Math.abs(Math.sin(u*12))*12,{f:"F2",s:1.7})],
[7,2,(u,t)=>tiny(0)+table(360,600)+guy("tubbs",200,830,{f:"F2",ar:O(u*4)*110,s:1.6})],
[7,2.5,(u,t)=>tiny(O(u*4)*3)+table(300,610)+ball(299,560,14)+guy("milo",110,700,{f:"F5"})+guy("tubbs",430,700+bob(t)*.3,{f:"F1",rot:-O(u*4)*18})],
[7,3.5,(u,t)=>tiny(-O(u*2)*22)+'<g transform="translate('+(-u*120)+' '+u*60+') rotate('+(-O(u*2)*22)+' 290 700)">'+table(310,600)+'</g>'+ball(300-O(u)*190,520+O(u)*120,16)+guy("milo",110,700+u*50,{f:"F5",rot:-20,al:100,ar:100})+guy("tubbs",430,660-u*20,{f:"F2",rot:-22,al:150,ar:150})+[0,1,2].map(i=>cup(420-((u+i*.3)%1)*360,560+((u+i*.3)%1)*200)).join("")],
[8,2,(u,t)=>tiny(-14)+guy("milo",270,860,{f:"F10",al:60+O(u*2)*40,ar:60+O(u*2)*40,s:2})+ball(270,520+(1-O(u*2.5))*-420,30)+(u>.45?star(130,500,28)+star(420,460,34,"#fff"):"")],
[8,2,(u,t)=>tiny(-14)+guy("tubbs",270,860+bob(t),{f:"F2",al:O(u*4)*130,ar:O(u*4)*130,s:1.9})],
[8,1.5,(u,t)=>sky()+rect(0,700,540,26,"#d9a86a")+guy("grant",270,790,{f:"F4",s:1.1+O(u*3)*.7,rot:(1-O(u*3))*40})],
[8,2.5,(u,t)=>sky()+'<path d="M200 420h140L540 960H0z" fill="#d9a86a" stroke="#1c1233" stroke-width="3"/>'+guy("grant",270,540+u*180,{f:"F4",s:.6+u*.9,al:165,ar:165,kl:Math.max(0,Math.sin(t*14))*16,kr:Math.max(0,-Math.sin(t*14))*16})+guy("milo",190,880-Math.abs(Math.sin(t*14))*30,{f:"F5",s:1.4,ar:120,kl:Math.max(0,Math.sin(t*14))*18,kr:Math.max(0,-Math.sin(t*14))*18})+ball(300,700-Math.abs(Math.sin(t*14))*30,22)],
];
window.draw=(i,u,t,caption)=>{const svg=document.getElementById("s");const words=caption.split(" ");let l=[""];for(const w of words){if((l[l.length-1]+" "+w).length>24)l.push("");l[l.length-1]=(l[l.length-1]+" "+w).trim();}
svg.innerHTML=window.SHOTS[i][2](u,t)+l.map((x,n)=>'<text x="270" y="'+(96+n*44)+'" font-size="36" text-anchor="middle" fill="#fff" stroke="#1c1233" stroke-width="9" paint-order="stroke" font-family="L">'+x+'</text>').join("")+'<text x="270" y="944" font-size="18" text-anchor="middle" fill="#6a6a85" font-family="L">ROUGH PREVIEW, not the final art</text>';};
</script>`;

// captions: each line cut into sentences, timed across its scene by word count
function captions(line, seconds) {
  const parts = line.match(/[^.!?]+[.!?]/g).map((s) => s.trim());
  const total = line.split(" ").length;
  let at = 0;
  return parts.map((p) => { const from = at; at += (p.split(" ").length / total) * seconds; return [from, p]; });
}

(async () => {
  const browser = await chromium.launch();
  const tab = await browser.newPage({ viewport: { width: 540, height: 960 } });
  await tab.setContent(page);
  await tab.evaluate(() => document.fonts.ready);
  const shots = await tab.evaluate(() => window.SHOTS.map((s) => [s[0], s[1]]));
  const length = {};
  for (const [scene, secs] of shots) length[scene] = (length[scene] || 0) + secs;
  const ff = cp.spawn("ffmpeg", ["-y", "-loglevel", "error", "-f", "image2pipe", "-framerate", String(FPS), "-i", "-",
    "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "21", "-movflags", "+faststart", OUT], { stdio: ["pipe", "inherit", "inherit"] });
  const done = new Promise((ok, no) => ff.on("close", (c) => (c ? no(new Error("ffmpeg " + c)) : ok())));
  // with a voice-over, each scene lasts exactly as long as its narration
  if (voice) {
    for (const s of shots) s[1] *= voice[s[0] - 1].seconds / length[s[0]];
    voice.forEach((v, n) => (length[n + 1] = v.seconds));
  }
  let scene = 0, inScene = 0, t = 0, drawn = 0, due = 0;
  for (let i = 0; i < shots.length; i++) {
    if (shots[i][0] !== scene) (scene = shots[i][0]), (inScene = 0);
    const caps = voice ? voice[scene - 1].parts : captions(lines[scene - 1], length[scene]);
    due += shots[i][1];
    const frames = Math.round(due * FPS) - drawn; // no drift against the sound
    drawn += frames;
    for (let f = 0; f < frames; f++) {
      const said = caps.filter((c) => c[0] <= inScene + f / FPS + 0.001).pop()[1];
      await tab.evaluate((a) => window.draw(...a), [i, f / frames, t, said]);
      if (!ff.stdin.write(await tab.screenshot({ type: "jpeg", quality: 90 }))) await new Promise((ok) => ff.stdin.once("drain", ok));
      t += 1 / FPS;
    }
    inScene += shots[i][1];
  }
  ff.stdin.end();
  await done;
  await browser.close();
  await addEnd(OUT, OUT);
  if (voice) {
    const silent = OUT.replace(".mp4", ".silent.mp4");
    fs.renameSync(OUT, silent);
    cp.execFileSync("ffmpeg", ["-y", "-loglevel", "error", "-i", silent, "-i", path.join(__dirname, "narration.wav"),
      "-af", "loudnorm=I=-16:TP=-1.5,apad", "-c:v", "copy", "-c:a", "aac", "-b:a", "128k", "-shortest", "-movflags", "+faststart", OUT]);
    fs.unlinkSync(silent);
  }
  console.log(OUT);
})().catch((e) => { console.error(e); process.exit(1); });
