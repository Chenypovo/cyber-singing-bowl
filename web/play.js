'use strict';
const stage = $('stage'), volume = $('vol'), mute = $('mute');
const canvas = $('rings'), pen = canvas.getContext('2d');
const rings = [], skins = {};
let pet, activePointer = null, hits = 0, lastVolume = .65;
let angle = null, inside = false, previousTime = 0;

function select(id) {
  if (pet?.id === id) return;
  if (!skins[id]) {
    const factory = id === 'real' ? makeReal : makePixel;
    const el = $(id);
    el.hidden = false;
    try {
      skins[id] = {id,el,art:factory(el.firstElementChild)};
    } catch (err) {
      if (id !== 'real') throw err;
      el.hidden = true;
      $('brass').disabled = true;
      $('brass').title = '写实模式需要 WebGL';
      return select('pixel');
    }
  }
  if (pet) {
    soundRub(pet.id,0);
    pet.el.hidden = true;
  }
  pet = skins[id];
  pet.el.hidden = false;
  Object.assign(pet,{spin:0,rub:0,e:0,lean:0,lv:0,last:-1,nextRing:0});
  angle = null;
  inside = false;
  rings.length = 0;
  $('brass').setAttribute('aria-pressed',id === 'real');
  $('retro').setAttribute('aria-pressed',id === 'pixel');
  cursor(id);
}
$('brass').onclick = () => select('real');
$('retro').onclick = () => select('pixel');
select('real');

function setVolume(value) {
  volume.value = value;
  if (value > 0) lastVolume = value;
  mute.setAttribute('aria-pressed',value === 0);
  mute.setAttribute('aria-label',value ? '静音' : '取消静音');
  master?.gain.setTargetAtTime(value ** 1.5,ctx.currentTime,.025);
}
volume.oninput = () => setVolume(+volume.value);
mute.onclick = () => setVolume(+volume.value ? 0 : lastVolume);

function strike(strength) {
  const t = performance.now()/1000;
  if (t - pet.last < .11) return;
  pet.last = t;
  pet.e = Math.min(1,pet.e*.6+strength);
  pet.lv = 1.1*strength;
  pet.nextRing = t+.65;
  rings.push(t);
  $('hits').textContent = ++hits;
  const id = pet.id;
  if (!window.AudioContext && !window.webkitAudioContext) {
    $('hint').textContent = '当前浏览器不支持声音，仍可轻敲体验';
    return;
  }
  // Unlock Web Audio on a user gesture, including the first touch on iOS.
  openSound();
  if (ctx.state === 'running') soundStrike(id,strength);
  else ctx.resume().then(() => soundStrike(id,strength));
}

function point(event) {
  const r = stage.getBoundingClientRect();
  const x = (event.clientX-r.left)/r.width;
  const y = (event.clientY-r.top)/r.height;
  const {cx,cy,flat,rx} = pet.art;
  const dx = x-cx, dy = (y-cy)/flat;
  return {x,y,angle:Math.atan2(dy,dx),radius:Math.hypot(dx,dy)/rx};
}
stage.onpointerdown = e => {
  if (!e.isPrimary || e.button !== 0) return;
  const q = point(e);
  if (!pet.art.hit(q.x,q.y) && q.radius>1.3) return;
  activePointer = e.pointerId;
  stage.setPointerCapture(activePointer);
  angle = q.angle;
  inside = true;
  strike(.78);
};
stage.onpointermove = e => {
  if (!e.isPrimary) return;
  const q = point(e);
  const hit = pet.art.hit(q.x,q.y);
  pet.art.look?.((q.x-.5)*stage.clientWidth,(q.y-.6)*stage.clientWidth);
  // A captured finger can follow a wider ellipse than the projected rim.
  if (e.pointerId === activePointer || (e.pointerType === 'mouse' && ctx)) {
    if (activePointer === null && hit && !inside && pet.rub < .1) strike(.54);
    if (q.radius>.22 && q.radius<2.5) {
      if (angle !== null) {
        const delta = q.angle-angle;
        pet.spin += Math.atan2(Math.sin(delta),Math.cos(delta));
      }
      angle = q.angle;
    } else angle = null;
  }
  inside = hit;
};
function release() {
  activePointer = angle = null;
  pet.spin = 0;
}
stage.onlostpointercapture = stage.onpointercancel = release;
stage.onpointerleave = () => {
  if (activePointer === null) { inside = false; angle = null; }
};
stage.onclick = e => { if (e.detail === 0) strike(.78); };
stage.oncontextmenu = e => e.preventDefault();
document.addEventListener('visibilitychange',() => {
  if (document.hidden) {
    release();
    soundRub(pet.id,0);
    pet.rub = 0;
    ctx?.suspend();
  }
});

function fit() {
  const d = Math.min(devicePixelRatio,2);
  canvas.width = canvas.clientWidth*d;
  canvas.height = canvas.clientHeight*d;
  pen.setTransform(d,0,0,d,0,0);
}
new ResizeObserver(fit).observe(canvas);
fit();

function frame(ms) {
  requestAnimationFrame(frame);
  const t = ms/1000;
  if (t-previousTime < (pet.e>.03 || pet.rub>.01 ? .015 : .04)) return;
  const dt = Math.min(.09,t-previousTime);
  previousTime = t;
  pet.e *= Math.exp(-dt/2.4);
  pet.spin *= Math.exp(-dt*.82);
  const target = clamp((Math.abs(pet.spin)-1.6)/3);
  const old = pet.rub;
  pet.rub += (target-old)*(1-Math.exp(-dt/(target>old?.42:.85)));
  if (pet.rub<.002 && !target) pet.rub=0;
  if (old !== pet.rub) soundRub(pet.id,pet.rub);
  pet.lv += (-60*pet.lean-4*pet.lv)*dt;
  pet.lean += pet.lv*dt;
  const energy = clamp(pet.e+pet.rub);
  pet.art.draw(pet,t,energy);
  if (energy>.18 && t>pet.nextRing) {
    rings.push(t);
    pet.nextRing=t+.8;
  }
  pen.clearRect(0,0,canvas.clientWidth,canvas.clientHeight);
  for (let i=rings.length-1;i>=0;i--) {
    const a = Math.max(0,(t-rings[i])/2.5);
    if (a>=1 || calm) { rings.splice(i,1); continue; }
    const w = stage.clientWidth;
    const radius = w*(.29+.68*(1-(1-a)**2));
    pen.strokeStyle = 'rgba(34,102,93,'+.68*(1-a)**2+')';
    pen.lineWidth = 1.8-a;
    pen.beginPath();
    pen.ellipse(canvas.clientWidth/2,canvas.clientHeight*.51+w*.294,radius,radius*.12,0,0,2*Math.PI);
    pen.stroke();
  }
}
requestAnimationFrame(frame);
