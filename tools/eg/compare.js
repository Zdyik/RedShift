// This page runs from file://. No network requests or external libraries.
const $ = id => document.getElementById(id);
const all = (selector, root = document) => [...root.querySelectorAll(selector)];
const cards = all('main > [data-cat]');
const tabs = all('[data-group]');
const area = $('area'), query = $('query'), bar = $('bar');
const clipButtons = all('[data-clip]');
let group = '', stopActive = () => {};

function pressed(list, active) {
  for (const button of list) button.setAttribute('aria-pressed', String(active(button)));
}

function photo(figure, src, kind, name) {
  figure.className = kind;
  const label = kind === 'before' ? '改前' : '改后';
  if (!src) {
    figure.textContent = label + ' · 待补拍';
    figure.classList.add('empty');
    return;
  }
  if (!figure.firstElementChild) figure.replaceChildren($('photo').content.cloneNode(true));
  const link = figure.firstElementChild, img = link.querySelector('img');
  link.href = img.src = src;
  img.alt = label + ' · ' + name;
  link.setAttribute('aria-label', img.alt + '，打开原图');
  link.querySelector('span').textContent = label + ' ↗';
}

function compare(pair, view, mode = 'both') {
  pair.classList.toggle('single', mode !== 'both');
  ['before', 'after'].forEach((kind, i) => {
    const figure = pair.children[i];
    figure.hidden = mode !== 'both' && mode !== kind;
    if (!figure.hidden) photo(figure, view[kind], kind, view.name);
  });
}

// Share the playback clock. Keep the current and next image only; on a
// slow device skip to the correct timestamp instead of building up a queue.
function player(key, controls, figure) {
  const {title, fps, paths} = media.clips[key];
  controls.replaceChildren($('player').content.cloneNode(true));
  const play = controls.querySelector('button'), slide = controls.querySelector('input');
  const counter = controls.querySelector('output');
  slide.max = paths.length - 1;
  slide.setAttribute('aria-label', title);
  let request = 0, start;
  const next = new Image();
  function show(i) {
    slide.value = i;
    photo(figure, paths[i], 'after', title);
    next.src = paths[(i + 1) % paths.length];
    counter.textContent = (i / fps).toFixed(2) + 's · ' + (i + 1) + '/' + paths.length;
  }
  function stop() {
    cancelAnimationFrame(request);
    request = 0;
    play.textContent = '播放';
  }
  function tick(now) {
    const frame = Math.floor(Math.max(0, now - start) * fps / 1000) % paths.length;
    if (slide.valueAsNumber !== frame) show(frame);
    request = requestAnimationFrame(tick);
  }
  slide.oninput = () => { stopActive(); show(slide.valueAsNumber); };
  play.onclick = () => {
    if (request) return stop();
    stopActive();
    stopActive = stop;
    play.textContent = '暂停';
    start = performance.now() - 1000 * slide.valueAsNumber / fps;
    request = requestAnimationFrame(tick);
  };
  show(0);
  return {play, stop};
}

let zone = '3', angle = 'vista', mode = 'after';
function night() {
  stopActive();
  const key = angle + zone;
  const district = document.querySelector('[data-zone="' + zone + '"]');
  const camera = document.querySelector('[data-angle="' + angle + '"]');
  $('scene').textContent = district.textContent + ' · ' + camera.textContent;
  pressed(all('[data-zone]'), b => b === district);
  pressed(all('[data-angle]'), b => b === camera);
  pressed(all('[data-mode]'), b => b.dataset.mode === mode);
  pressed(clipButtons, b => mode === 'after' && b.dataset.clip === key);
  document.querySelector('.showcase').classList.toggle('both', mode === 'both');
  compare($('night'), media.neon[key], mode);
  $('controls').replaceChildren();
  if (mode === 'after' && media.clips[key])
    return player(key, $('controls'), $('night').children[1]);
}
for (const b of all('[data-zone]')) b.onclick = () => {zone = b.dataset.zone; night();};
for (const b of all('[data-angle]')) b.onclick = () => {angle = b.dataset.angle; night();};
for (const b of all('[data-mode]')) b.onclick = () => {mode = b.dataset.mode; night();};
for (const b of clipButtons) b.onclick = () => {
  zone = b.dataset.clip.slice(-1);
  angle = b.dataset.clip.slice(0, -1);
  mode = 'after';
  night().play.click();
};

for (const [key, shots] of Object.entries(media.views)) {
  const card = $(key), buttons = all('[data-index]', card);
  function select(index) {
    const shot = shots[index];
    pressed(buttons, b => +b.dataset.index === index);
    compare(card.querySelector('.pair'), shot, shot.extra ? 'after' : 'both');
  }
  for (const b of buttons) b.onclick = () => {stopActive(); select(+b.dataset.index);};
  select(Math.max(0, shots.findIndex(v => v.before && v.after)));
  if (!media.clips[key]) continue;
  const {title, paths, fps} = media.clips[key];
  const details = document.createElement('details');
  details.innerHTML = '<summary></summary><div></div><figure></figure>';
  details.firstElementChild.textContent = '改后实录 · ' + title + ' · ' + paths.length + ' 张 · 每秒 ' + fps + ' 帧';
  let clip;
  details.ontoggle = () => {
    if (!details.open) return clip?.stop();
    if (!clip) clip = player(key, details.querySelector('div'), details.lastElementChild);
  };
  card.querySelector('.motion').append(details);
}
const searchText = cards.map(card => (card.textContent + ' ' +
  Object.keys(card.id === 'neon' ? media.neon : {}).join(' ') + ' ' +
  all('[title]', card).map(b => b.title).join(' ')).toLowerCase());
function filter(scroll) {
  stopActive();
  pressed(tabs, b => b.dataset.group === group);
  const words = query.value.toLowerCase().trim().split(/\s+/);
  let visible = 0;
  cards.forEach((card, i) => {
    card.hidden = Boolean((group && card.dataset.cat !== group) ||
      (area.value && card.dataset.area !== area.value) || !words.every(w => searchText[i].includes(w)));
    if (!card.hidden && card.id !== 'neon') visible++;
  });
  $('none').hidden = visible > 0 || !$('neon').hidden;
  $('guide').hidden = visible === 0;
  $('result').textContent = group === 'neon' && !$('neon').hidden ? '六区夜景' :
    visible + ' / ' + (cards.length - 1) + ' 项';
  if (scroll && bar.getBoundingClientRect().top < 0) bar.scrollIntoView();
}
function clearFilters() {group = ''; query.value = area.value = ''; filter(false);}
for (const b of tabs) b.onclick = () => {
  group = b.dataset.group;
  if (group === 'neon') area.value = query.value = '';
  filter(true);
};
area.onchange = query.oninput = () => filter(true);
$('clear').onclick = () => {clearFilters(); bar.scrollIntoView();};
function revealHash() {
  const card = cards.find(el => '#' + el.id === location.hash);
  if (!card) return;
  if (card.hidden) clearFilters();
  card.scrollIntoView();
}
document.addEventListener('visibilitychange', () => {if (document.hidden) stopActive();});
window.addEventListener('hashchange', revealHash);
night();
filter(false);
revealHash();
