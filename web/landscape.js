// Paint a responsive ink landscape. Keep the sun and the ridgelines circular
// and natural even on very narrow screens.
function landscape(){
  const paper=document.getElementById('paper');
  const w=paper.width=Math.round(paper.clientWidth*1.5);
  const h=paper.height=Math.round(paper.clientHeight*1.5);
  const g=paper.getContext('2d'),r=rng(717);
  const portrait=w<h, lake=h*.61;
  const grad=(a,b,colors)=>{
    const f=g.createLinearGradient(0,a,0,b);
    colors.forEach((c,i)=>f.addColorStop(i/(colors.length-1),c));
    return f;
  };
  g.fillStyle=grad(0,h,['#faf6eb','#f5efdf','#fff7e7','#dbe3d9','#f3f1e6']);
  g.fillRect(0,0,w,h);
  const sunX=w*(portrait?.83:.748), sunY=h*(portrait?.342:.305);
  const radius=Math.min(w*.047,h*.043);
  g.fillStyle=grad(sunY-radius,sunY+radius,['#cf5a39','#ed9671']);
  g.beginPath();g.arc(sunX,sunY,radius,0,Math.PI*2);g.fill();
  function pine(x,y,s){
    g.save();g.translate(x,y);g.scale(s,s);
    g.fillRect(-.012,-1,.024,1);
    for(let j=0;j<45;j++){
      const a=r()*.83;
      g.beginPath();g.moveTo(0,a-1);
      g.lineTo((r()-.5)*(.15+a*.51),a-.94+r()*.1);
      g.lineTo(0,a-.91);g.fill();
    }
    g.restore();
  }
  function ridge(side,layer,height,reach,color){
    if(portrait) height *= .85;
    const n=Math.ceil(w*reach),y0=lake+h*(layer-2)*.032;
    const ys=new Float32Array(n);
    for(let i=0;i<n;i++){
      const u=i/n;
      ys[i]=y0-h*height*(1-u**1.25)*(.7+.2*Math.sin(8*u+side*3+layer)+.1*Math.sin(21*u+layer));
    }
    for(let step=n/5;step>1;step*=.51){
      let a=r(),b=r(),t=0;
      for(let i=0;i<n;i++){
        if(t>=1){a=b;b=r();t=0}
        ys[i]+=(a+(b-a)*t-.5)*Math.pow(step/n,.76)*height*h*.85;
        t+=1/step;
      }
    }
    g.save();
    if(side){g.translate(w,0);g.scale(-1,1)}
    g.fillStyle=grad(y0-height*h,y0,[color,color+'cb',color+'08']);
    g.beginPath();g.moveTo(0,y0);
    for(let i=0;i<n;i++)g.lineTo(i,ys[i]);
    g.lineTo(n,y0);g.fill();
    for(let i=0;i<n;i++){
      g.globalAlpha=r()*.15;
      g.fillRect(i,ys[i],r()*6,r()*(y0-ys[i]));
      if(layer>1&&r()<.16){
        g.globalAlpha=.65;
        pine(i,ys[i]+2,h*(.004+r()**3*.035)*(1-i/n));
      }
    }
    g.restore();
  }
  for(const side of [0,1]){
    ridge(side,0,.23,.68,'#abc0b4');
    ridge(side,1,.29,.48,'#85a59f');
    ridge(side,2,.25,.36,'#4d807a');
    ridge(side,3,.16,.25,'#235655');
  }
  g.fillStyle=grad(lake,h,['#fff9eb00','#fff9eb70','#f3eee100']);
  g.fillRect(0,lake,w,h-lake);
  for(let i=0;i<800;i++){
    const y=lake+r()**2*h*.4,x=r()*w;
    g.fillStyle=r()<.55?'#fffef1aa':'#54807c29';
    g.fillRect(x,y,r()**3*w*.12,r()*2);
  }
  g.fillStyle='#284440';
  for(const [x,y,k] of [[.2,.32,1],[.23,.3,.72],[.25,.335,.55],[.18,.345,.44]]){
    g.save();g.translate(w*(portrait?x*.81:x),h*(portrait?y+.04:y));
    const a=k*Math.min(w/750,h/700);
    g.scale(a,a);g.rotate(-.2);
    g.fill(new Path2D('M-14 -6 Q-6 -6 0 0 Q5 -5 14 -3 Q6 -3 0 4 Q-6 -4 -14 -6'));g.restore();
  }
  const im=g.getImageData(0,0,w,h),d=im.data;
  for(let i=0;i<d.length;i+=4){
    const v=(r()-.5)*18;
    d[i]+=v;d[i+1]+=v;d[i+2]+=v;
  }
  g.putImageData(im,0,0);
}
new ResizeObserver(landscape).observe(document.body);
