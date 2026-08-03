let state = null;

const $ = (s)=>document.querySelector(s);
const el = (tag, cls)=>{ const x=document.createElement(tag); if(cls) x.className=cls; return x; };
const wrap = ()=>$('.wrap');

function send(name, data){
  fetch(`https://${GetParentResourceName()}/${name}`, {
    method:'POST',
    headers:{'Content-Type':'application/json'},
    body: JSON.stringify(data||{})
  });
}

function showUI(){ if(wrap()) wrap().style.display = 'block'; }
function hideUI(){ if(wrap()) wrap().style.display = 'none'; }

function toast(msg){
  const t = $('#toast');
  t.textContent = msg;
  t.style.display = 'block';
  setTimeout(()=>t.style.display='none', 2000);
}

function prereqText(node){
  if(!node.prereq || !node.prereq.length) return 'None';
  return node.prereq.map(p=>`${p.id} (${p.lvl||1})`).join(', ');
}

function nodeLevel(treeKey, nodeId){
  return (state.unlocks?.[treeKey]?.[nodeId]) || 0;
}

function getAvailablePoints(treeKey){
  if(state?.global && typeof state.global.points === 'number') return state.global.points;
  if(typeof state?.points === 'number') return state.points;
  return (state.points?.[treeKey] || 0);
}

function canUnlock(treeKey, node){
  const lvl = nodeLevel(treeKey, node.id);
  if(lvl >= (node.max || 1)) return [false, 'Maxed'];
  const cost = node.cost || 1;
  if(getAvailablePoints(treeKey) < cost) return [false, 'Not enough points'];
  for(const p of (node.prereq||[])){
    const cur = nodeLevel(treeKey, p.id);
    if(cur < (p.lvl || 1)) return [false, 'Missing prereqs'];
  }
  return [true, 'Unlock'];
}

function render(){
  const trees = $('#trees'); trees.innerHTML = '';
  const meta = $('#meta'); meta.innerHTML = '';

  if(!state) return;

  // meta / respec info
  const m = el('div');
  const res = state.respec || {};
  const globalRank = state.global?.rank ?? (state.ranks ? state.ranks[Object.keys(state.ranks)[0]] : 0);
  const globalXP = state.global?.xp ?? 0;
  const globalNextXP = state.global?.nextXP ?? 0;
  const globalPoints = state.global?.points ?? getAvailablePoints(Object.keys(state.trees||{})[0]);
  const line = `Global Rank ${globalRank} ??? XP ${globalXP} / ${globalNextXP} ??? Points ${globalPoints}`;
  const resLine = res.Enabled ? `Respec: $${res.CostAmount || 0} from ${res.CostMoneyType||'bank'} ??? ${res.CooldownHours||0}h cooldown${res.AllowAll?' ??? Global allowed':''}` : 'Respec disabled';
  m.textContent = `${line}   ???   ${resLine}`;
  meta.appendChild(m);

  Object.entries(state.trees).forEach(([key, tree])=>{
    const box = el('div','tree');

    const bar = el('div','bar');
    const h2 = el('h2'); h2.textContent = tree.label;
    const right = el('div');
    
    // Display rank and XP with progress bar
    const rankInfo = el('div','rank-info');
    const rankValue = state.global?.rank ?? (state.ranks?.[key] || 1);
    const rank = el('span','rank'); rank.textContent = `Rank: ${rankValue}`;
    const xp = el('span','xp'); 
    const currentXP = state.global?.xp ?? (state.xp?.[key] || 0);
    const nextXP = state.global?.nextXP ?? (state.nextXP?.[key] || 100);
    xp.textContent = `XP: ${currentXP} / ${nextXP}`;
    
    // Progress bar
    const progressBar = el('div','progress-container');
    const progress = el('div','progress-bar');
    const pct = Math.min((currentXP / nextXP) * 100, 100);
    progress.style.width = pct + '%';
    progressBar.appendChild(progress);
    
    rankInfo.appendChild(rank);
    rankInfo.appendChild(xp);
    right.appendChild(rankInfo);
    right.appendChild(progressBar);

    const pts = el('span','points'); pts.textContent = `Points: ${getAvailablePoints(key)}`;
    right.appendChild(pts);

    if((state.respec?.Enabled) === true){
      const rb = el('button','small danger'); rb.textContent = 'Respec';
      rb.onclick = ()=>{
        if(confirm(`Respec ${tree.label}? This will refund points from this tree.`)){
          send('respec', { scope: key });
        }
      };
      right.appendChild(rb);
    }

    bar.appendChild(h2); bar.appendChild(right);
    box.appendChild(bar);

    tree.nodes.forEach(n=>{
      const row = el('div','node');
      const left = el('div');
      const title = el('div'); title.textContent = `${n.label} `;
      const badge = el('span','badge'); badge.textContent = `Lv ${nodeLevel(key,n.id)}/${n.max||1}`; title.appendChild(badge);
      const meta = el('div','meta'); meta.textContent = n.desc;
      const pre = el('div','prereq'); pre.textContent = `Requires: ${prereqText(n)}`;
      left.appendChild(title); left.appendChild(meta); left.appendChild(pre);

      const btn = el('button');
      const [ok, text] = canUnlock(key,n);
      btn.textContent = text;
      btn.disabled = !ok;
      btn.onclick = ()=> send('unlock', {tree:key, node:n.id});
      row.appendChild(left); row.appendChild(btn);
      box.appendChild(row);
    });

    trees.appendChild(box);
  });
}

window.addEventListener('message', (e)=>{
  const { action, data, message } = e.data || {};
  if(action === 'open'){
    state = data || {};
    showUI();
    render();
  } else if(action === 'refresh'){
    state.points = data.points; state.xp = data.xp; state.unlocks = data.unlocks;
    if(data.global) state.global = data.global;
    render();
  } else if(action === 'updateXP'){
    // Live XP update for progress bar
    if(data && data.tree && state.xp && state.ranks && state.nextXP){
      state.xp[data.tree] = data.xp;
      state.ranks[data.tree] = data.rank;
      state.nextXP[data.tree] = data.nextXP;
      if(data.global) state.global = data.global;
      render();
    }
  } else if(action === 'toast'){
    toast(message);
  } else if(action === 'hide'){
    hideUI();
  }
});

$('#close').addEventListener('click', ()=>{ hideUI(); send('close', {}); });
$('#respecAll').addEventListener('click', ()=>{
  if(!(state?.respec?.Enabled)) return;
  if(!(state?.respec?.AllowAll)) return;
  if(confirm('Respec ALL trees? This refunds all spent points.')){
    send('respec', { scope: 'all' });
  }
});

window.addEventListener('keydown', (e)=>{ if(e.key === 'Escape'){ hideUI(); send('close', {}); }});
