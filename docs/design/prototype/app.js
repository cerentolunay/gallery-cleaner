"use strict";
const words={
 "preview": [
  "Gallery Cleaner · Tıklanabilir prototip",
  "Gallery Cleaner · Clickable prototype"
 ],
 "appBack": [
  "Geri",
  "Back"
 ],
 "language": [
  "Dil",
  "Language"
 ],
 "theme": [
  "Tema",
  "Theme"
 ],
 "platform": [
  "Platform örneği",
  "Platform example"
 ],
 "reset": [
  "Baştan başla",
  "Start over"
 ],
 "systemTheme": [
  "Sistem",
  "System"
 ],
 "light": [
  "Açık",
  "Light"
 ],
 "dark": [
  "Koyu",
  "Dark"
 ],
 "android": [
  "Android",
  "Android"
 ],
 "ios": [
  "iOS",
  "iOS"
 ],
 "welcome": [
  "Galerini gözden geçir",
  "Review your library"
 ],
 "welcomeBody": [
  "Fotoğrafları tek tek incele. Adayları görmek, onları galeriden kaldırmaz.",
  "Review each photo. Marking candidates leaves them in your library."
 ],
 "begin": [
  "Başla",
  "Get started"
 ],
 "permission": [
  "Fotoğraf erişimi",
  "Photo access"
 ],
 "permissionBody": [
  "Bu prototipte erişim yalnız sentetik fotoğraflar için canlandırılır.",
  "Photo access is simulated with sample photos only."
 ],
 "full": [
  "Tüm örnek fotoğraflar",
  "All sample photos"
 ],
 "limited": [
  "Seçili örnek fotoğraflar",
  "Selected sample photos"
 ],
 "denied": [
  "İzni reddet",
  "Deny access"
 ],
 "blocked": [
  "Fotoğraf erişimi yok",
  "No photo access"
 ],
 "blockedBody": [
  "Erişimi yönetebilir veya başlangıca dönebilirsin.",
  "Manage access or return to the start."
 ],
 "manage": [
  "Erişimi yönet",
  "Manage access"
 ],
 "home": [
  "Galeri temizliği",
  "Gallery cleanup"
 ],
 "homeBody": [
  "Bir albüm ya da tarih aralığı seç ve incelemeye başla.",
  "Choose an album or date range to start reviewing."
 ],
 "limitedNote": [
  "Seçili fotoğraflara erişim",
  "Access to selected photos"
 ],
 "limitedDetail": [
  "Bu oturumda yalnız seçili örnekler görünür.",
  "Only the selected samples appear in this session."
 ],
 "new": [
  "Yeni oturum",
  "New session"
 ],
 "resume": [
  "Oturuma devam et",
  "Resume session"
 ],
 "history": [
  "Geçmiş",
  "History"
 ],
 "settings": [
  "Ayarlar",
  "Settings"
 ],
 "filter": [
  "İncelenecek fotoğraflar",
  "Photos to review"
 ],
 "filterBody": [
  "Bir albüm ve tarih aralığı seç.",
  "Choose an album and date range."
 ],
 "album": [
  "Albüm",
  "Album"
 ],
 "date": [
  "Tarih",
  "Date"
 ],
 "all": [
  "Tümü",
  "All"
 ],
 "camera": [
  "Kamera",
  "Camera"
 ],
 "other": [
  "Diğer",
  "Other"
 ],
 "recent": [
  "Son çekimler",
  "Recent photos"
 ],
 "apply": [
  "Fotoğrafları göster",
  "Show photos"
 ],
 "empty": [
  "Bu filtreyle fotoğraf yok.",
  "No photos match this filter."
 ],
 "swipe": [
  "Fotoğrafı incele",
  "Review photo"
 ],
 "swipeBody": [
  "Tutmak için sağa, silme adayı yapmak için sola kaydır. Aday inceleme listesine eklenir ve fotoğraf galerinde kalır.",
  "Swipe right to keep or left to mark for removal review. Marking a candidate adds it to the review list and keeps the photo in your library."
 ],
 "progress": [
  "Oturum ilerlemesi",
  "Session progress"
 ],
 "photoAlt": [
  "Kayalık koy ve turkuaz deniz, sentetik örnek",
  "Rocky cove and teal sea, synthetic sample"
 ],
 "keep": [
  "Tut",
  "Keep"
 ],
 "candidate": [
  "Silme adayı yap",
  "Mark for removal review"
 ],
 "undo": [
  "Geri al",
  "Undo"
 ],
 "review": [
  "Adayları incele",
  "Review candidates"
 ],
 "pause": [
  "Duraklat",
  "Pause"
 ],
 "favorite": [
  "Bu örnek fotoğraf galeride kalp/yıldız ile favori işaretlenmiş. Yanlışlıkla silme listesine girmesini önlemek için aday seçimi kapalı. Tut veya sağa kaydır ile devam et.",
  "This sample is marked as a favorite with a heart/star in the gallery. Candidate selection is disabled to protect it from accidental removal. Choose Keep or swipe right to continue."
 ],
 "unknownFavorite": [
  "Favori durumu bilinmiyor. Devam etmek için Tut düğmesini kullan veya sağa kaydır.",
  "Favorite status is unknown. Choose Keep or swipe right to continue."
 ],
 "savedKeep": [
  "Fotoğraf tutuldu.",
  "Photo kept."
 ],
 "savedCandidate": [
  "Aday olarak işaretlendi. Fotoğraf galerinde duruyor.",
  "Marked as a candidate. The photo is still in your library."
 ],
 "undone": [
  "Son karar geri alındı.",
  "The last decision was undone."
 ],
 "snapBack": [
  "Kaydırma iptal edildi. Karar kaydedilmedi.",
  "Swipe cancelled. No decision was saved."
 ],
 "saving": [
  "Karar kaydediliyor",
  "Saving decision"
 ],
 "reviewBody": [
  "Öğeleri listeden çıkarabilir veya aday listesini iptal edebilirsin.",
  "Remove individual items or cancel the candidate list."
 ],
 "remove": [
  "Çıkar",
  "Remove"
 ],
 "clearPrompt": [
  "Aday listesini iptal et",
  "Cancel candidate list"
 ],
 "confirmPrompt": [
  "Onaya geç",
  "Continue to confirmation"
 ],
 "clearTitle": [
  "Aday listesini iptal et?",
  "Cancel the candidate list?"
 ],
 "clearBody": [
  "Fotoğraflar galeride kalır.",
  "Photos will remain in your library."
 ],
 "cancel": [
  "Vazgeç",
  "Cancel"
 ],
 "noCandidates": [
  "İncelenecek aday yok.",
  "No candidates to review."
 ],
 "confirm": [
  "Adaylarla devam et?",
  "Continue with candidates?"
 ],
 "confirmBody": [
  "Açık onaydan sonra ayrı bir sistem adımı canlandırılır.",
  "After you confirm, the prototype shows a separate simulated system step."
 ],
 "appConfirm": [
  "Onayla ve devam et",
  "Confirm and continue"
 ],
 "system": [
  "Sistem onayı simülasyonu",
  "System confirmation simulation"
 ],
 "androidBody": [
  "Gerçek Android onayı işletim sisteminde açılır. Burada yalnız sonucu seçiyorsun.",
  "Real Android confirmation opens in the operating system. Here you select a test outcome."
 ],
 "iosBody": [
  "Gerçek iOS onayı sistem tarafından gösterilir. Burada yalnız sonucu seçiyorsun.",
  "Real iOS confirmation is shown by the operating system. Here you select a test outcome."
 ],
 "success": [
  "Başarıyı canlandır",
  "Simulate success"
 ],
 "cancelled": [
  "Sistem iptalini canlandır",
  "Simulate system cancellation"
 ],
 "partial": [
  "Kısmi sonucu canlandır",
  "Simulate partial result"
 ],
 "unknown": [
  "Belirsiz sonucu canlandır",
  "Simulate unknown result"
 ],
 "busy": [
  "Sistem sonucu bekleniyor",
  "Waiting for the system result"
 ],
 "busyBody": [
  "Bu işlem sürerken ikinci bir sistem isteği gönderilemez.",
  "While this action is pending, another system request cannot be sent."
 ],
 "interrupt": [
  "Oturum kesintisini canlandır",
  "Simulate session interruption"
 ],
 "result": [
  "Oturum sonucu",
  "Session result"
 ],
 "resultSuccess": [
  "Doğrulanan örnek öğeler aşağıda.",
  "Confirmed sample items are shown below."
 ],
 "resultCancelled": [
  "Sistem onayı iptal edildi. İşlem gerçekleşmedi.",
  "System confirmation was cancelled. The action did not take place."
 ],
 "resultPartial": [
  "Bazı sonuçlar doğrulandı, bazı öğeler işlenemedi.",
  "Some results were confirmed and some items could not be processed."
 ],
 "resultUnknown": [
  "Bu işlem doğrulanamadı. Öğeler tamamlanmış sayılmıyor.",
  "This action could not be verified. Items are not counted as completed."
 ],
 "successCount": [
  "Doğrulandı",
  "Confirmed"
 ],
 "failedCount": [
  "Başarısız",
  "Failed"
 ],
 "cancelledCount": [
  "İptal",
  "Cancelled"
 ],
 "unknownCount": [
  "Doğrulanamadı",
  "Unverified"
 ],
 "resultSpace": [
  "Depolama tasarrufu hesaplanamadı.",
  "Storage savings could not be estimated."
 ],
 "done": [
  "Ana sayfaya dön",
  "Return home"
 ],
 "backReview": [
  "Aday listesine dön",
  "Return to candidates"
 ],
 "recovery": [
  "Durumu kontrol et",
  "Check status"
 ],
 "recoveryTitle": [
  "Bekleyen işlem",
  "Pending action"
 ],
 "recoveryBody": [
  "Yalnız kayıtlı işlem sonucu sorgulanır. Yeni sistem isteği gönderilmez.",
  "Only the saved result is checked. No new system request is sent."
 ],
 "check": [
  "Durumu yeniden sorgula",
  "Recheck status"
 ],
 "stillUnknown": [
  "Durum henüz doğrulanamadı.",
  "The status could not yet be verified."
 ],
 "historyBody": [
  "Son oturumun sonucu bu prototip oturumu boyunca okunabilir.",
  "The last session result is available while this prototype session is open."
 ],
 "noHistory": [
  "Henüz oturum sonucu yok.",
  "No session result yet."
 ],
 "settingsBody": [
  "Görünüm ve dil seçenekleri üstteki önizleme denetimlerindedir.",
  "Theme and language are available in the preview controls."
 ],
 "fixture": [
  "Sentetik örnek",
  "Synthetic sample"
 ]
};

const { start, apply, matches, candidates, currentPhoto, unresolved, swipeAction } = GalleryDemo;
const byId = id => document.getElementById(id);
const language = byId('language');
const theme = byId('theme');
const platform = byId('platform');
const preview = byId('preview');
const reset = byId('reset');
const announcement = byId('prototype-announcement');
const feedbackKeys = {
  keep: 'savedKeep', candidate: 'savedCandidate', undone: 'undone',
  snapBack: 'snapBack', protected: 'unknownFavorite',
  empty: 'empty', stillUnknown: 'stillUnknown'
};
let state = start();
const isTr = () => language.value === 'tr';
const t = key => words[key][isTr() ? 0 : 1];

function node(tag, classes, text) {
  const result = document.createElement(tag);
  if (classes) result.className = classes;
  if (text !== undefined) result.textContent = text;
  return result;
}
function countLabel(count) {
  return isTr() ? count + ' aday' : count + (count === 1 ? ' candidate' : ' candidates');
}
function button(label, action, opts = {}) {
  const result = node('button', (opts.classes || 'action primary'), t(label));
  result.type = 'button';
  result.disabled = Boolean(opts.disabled);
  result.dataset.action = action;
  result.dataset.focusKey = opts.value === undefined ? label : label + '_' + opts.value;
  result.addEventListener('click', () => dispatch(action, opts.value));
  return result;
}
function dispatch(action, value) {
  const before = state;
  const after = apply(before, action, value);
  if (before === after) return;
  if (action === 'reset') window.scrollTo(0, 0);
  const focusKey = action === 'back' && after.screen === 'review'
    ? ({ clear: 'clearPrompt', confirm: 'confirmPrompt' })[before.screen] : null;
  render(after, before.screen !== after.screen, focusKey);
  let feedback = after.screen === 'decision' ? 'saving' : feedbackKeys[after.feedback];
  if (after.feedback === 'protected' && currentPhoto(after)?.favorite === true) feedback = 'favorite';
  const message = feedback ? t(feedback) : '';
  if (announcement.textContent !== message) announcement.textContent = message;
  const reduced = matchMedia('(prefers-reduced-motion: reduce)').matches;
  if (after.screen === 'decision') {
    window.setTimeout(() => {
      if (state === after) dispatch('decisionReady');
    }, reduced ? 0 : 180);
  }
  if (after.screen === 'busy') {
    window.setTimeout(() => {
      if (state === after) dispatch('settle');
    }, 1800);
  }
}

function choice(label, values, selected, onchange) {
  const line = node('label', 'choice');
  line.append(node('span', '', t(label)));
  const menu = node('select', 'field-select');
  menu.dataset.focusKey = label;
  values.forEach(([value, key]) => {
    const option = node('option', '', t(key));
    option.value = value;
    menu.append(option);
  });
  menu.value = selected;
  menu.addEventListener('change', () => onchange(menu.value));
  line.append(menu);
  return line;
}
function note(text, style = '') {
  return node('p', 'banner ' + style, text);
}
const sampleLabel = photo => t('fixture') + ' ' + photo.number;

const photoDescriptions = {
 'cove-a': ['Kayalık koy ve deniz', 'Rocky cove and sea'],
 'cove-b': ['Yağmurlu pencere yanında kırmızı kupa', 'Red mug by a rainy window'],
 'cove-g': ['Çayırlardan tepelere uzanan patika', 'Path through grass toward hills'],
 'cove-c': ['Minderde uyuyan turuncu kedi', 'Orange cat sleeping on a cushion'],
 'cove-d': ['Kiremit renkli duvara yaslı bisiklet', 'Bicycle against a terracotta wall'],
 'cove-e': ['Mavi kasede limonlar', 'Lemons in a blue bowl'],
 'cove-f': ['Sonbahar yaprakları altında bank', 'Bench beneath autumn leaves']
};
const photoSource = photo => photo.id === 'cove-a' ? '../high-fidelity/coast.png' : 'photos/' + photo.id + '.png';
const photoDescription = photo => photoDescriptions[photo.id][isTr() ? 0 : 1];
function illustration(photo, allowSwipe) {
  const figure = node('figure', 'photo');
  const image = node('img');
  image.src = photo ? photoSource(photo) : '../high-fidelity/coast.png';
  image.alt = photo ? photoDescription(photo) : t('photoAlt');
  image.width = 1448;
  image.height = 1086;
  image.draggable = false;
  const caption = node('figcaption');
  const date = photo ? new Intl.DateTimeFormat(language.value, {dateStyle:'medium',timeZone:'UTC'}).format(new Date(Date.UTC(2026,11,photo.day))) : '';
  caption.append(node('span','',photo ? sampleLabel(photo) : t('fixture')),node('span','',date));
  figure.append(image, caption);
  if (allowSwipe) bindSwipe(image);
  return figure;
}
function bindSwipe(image) {
  let startPoint;
  image.addEventListener('pointerdown', event => {
    if (event.button !== 0 || !event.isPrimary || state.screen !== 'swipe') return;
    startPoint = { id: event.pointerId, x: event.clientX, y: event.clientY, time: event.timeStamp };
    image.setPointerCapture(event.pointerId);
  });
  image.addEventListener('pointermove', event => {
    if (!startPoint || event.pointerId !== startPoint.id) return;
    const x = event.clientX - startPoint.x;
    const y = event.clientY - startPoint.y;
    if (Math.abs(x) > Math.abs(y) && !matchMedia('(prefers-reduced-motion: reduce)').matches) {
      image.style.transform = 'translateX(' + Math.max(-90, Math.min(90, x)) + 'px)';
    }
  });
  image.addEventListener('pointercancel', () => {
    startPoint = null;
    image.style.transform = '';
  });
  image.addEventListener('pointerup', event => {
    if (!startPoint || event.pointerId !== startPoint.id) return;
    const dx = event.clientX - startPoint.x;
    const dy = event.clientY - startPoint.y;
    const decision = swipeAction(dx,dy,event.timeStamp-startPoint.time,image.clientWidth);
    startPoint = null;
    if (decision) {
      dispatch('decide', decision);
    } else if (Math.abs(dx) > 4 && Math.abs(dx) > Math.abs(dy)) {
      if (matchMedia('(prefers-reduced-motion: reduce)').matches) {
        dispatch('snapBack');
        return;
      }
      image.classList.add('snap');
      image.style.transform = '';
      const finish = () => { if (image.isConnected) dispatch('snapBack'); };
      image.addEventListener('transitionend', finish, {once:true});
      window.setTimeout(finish, 170);
    } else {
      image.style.transform = '';
    }
  });
}

function actions(body, ...children) {
  const wrap = node('div', 'actions');
  wrap.append(...children);
  body.append(wrap);
}
function buttonRow(body, ...children) {
  const row = node('div','actions pair');
  row.append(...children);
  body.append(row);
}
const secondary = 'action secondary';
const quiet = 'action quiet';
const opts = (classes, value, disabled) => ({ classes, value, disabled });
function B(label, action, classes=secondary, value, disabled=false) {
  return button(label, action, opts(classes, value, disabled));
}

function renderPermission(body, blocked) {
  if (blocked) {
    actions(body,B('manage','permission','action primary'),B('appBack','back',quiet));
    return;
  }
  actions(body,B('full','grant','action primary','full'),
    B('limited','grant',secondary,'limited'),B('denied','grant',quiet,'denied'));
}
function renderHome(body) {
  if (state.permission === 'limited') {
    body.append(note(t('limitedNote') + ' · ' + t('limitedDetail'), 'warn'));
  }
  if (unresolved(state)) actions(body,B('recovery','recovery','action primary'));
  else if (state.pausedScreen) {
    actions(body,B('resume','resume','action primary'),B('new','new'));
  } else actions(body,B('new','new','action primary'));
  buttonRow(body,B('history','history',quiet),B('settings','settings',quiet));
}
function renderFilter(body) {
  body.append(choice('album',[['all','all'],['camera','camera'],['other','other']],state.album,
    option=>dispatch('filter',{key:'album',option})));
  body.append(choice('date',[['all','all'],['recent','recent']],state.date,
    option=>dispatch('filter',{key:'date',option})));
  if (state.feedback === 'empty') body.append(note(t('empty'),'warn'));
  actions(body,B('apply','begin','action primary'));
}
function renderSwipe(body) {
  const waiting = state.screen === 'decision';
  const cursor = waiting ? state.cursor - 1 : state.cursor;
  const photo = currentPhoto({ ...state, cursor });
  const shown = cursor + 1;
  const progress = node('div','progress-line');
  progress.append(node('span','',t('progress')),node('strong','',Math.min(shown,state.ids.length)+' / '+state.ids.length));
  body.append(progress);
  if (photo) body.append(illustration(photo, !waiting));
  const message = node('div','status-line');
  message.dataset.decisionFeedback = '';
  if (waiting) message.append(note(t('saving')));
  else if (state.feedback === 'candidate') message.append(note(t('savedCandidate'),'candidate'));
  else if (state.feedback === 'keep') message.append(note(t('savedKeep'),'keep'));
  else if (state.feedback === 'undone') message.append(note(t('undone')));
  else if (state.feedback === 'snapBack') message.append(note(t('snapBack')));
  if (photo?.favorite === true) message.append(note(t('favorite'),'keep'));
  if (photo?.favorite === null) message.append(note(t('unknownFavorite'),'warn'));
  body.append(message);
  buttonRow(body,B('keep','decide','action keep','keep',waiting||!photo),
    B('candidate','decide','action candidate','candidate',waiting||photo?.favorite!==false));
  buttonRow(body,B('undo','undo',secondary,undefined,waiting||!state.decisions.length),
    B('review','review','action primary',undefined,waiting));
  actions(body,B('pause','pause',quiet,undefined,waiting));
}
function renderReview(body) {
  const items = candidates(state);
  if (items.length) {
    const list = node('ul','rows');
    items.forEach(photo => {
      const line = node('li');
      const image = node('img'); image.src = photoSource(photo); image.alt = '';
      image.width=48;image.height=48;
      const label = node('span','',sampleLabel(photo));
      const remove = B('remove','remove','small-action',photo.id);
      remove.setAttribute('aria-label',t('remove')+' · '+label.textContent);
      line.append(image,label,remove);list.append(line);
    });
    body.append(node('p','review-count',countLabel(items.length)),list);
  } else body.append(note(t('noCandidates')));
  actions(body,B('confirmPrompt','confirmPrompt','action primary',undefined,!items.length),
    B('clearPrompt','clearPrompt',secondary,undefined,!items.length),
    B('undo','undo',quiet,undefined,!state.decisions.length),B('pause','pause',quiet));
}
function renderSystem(body) {
  const items = candidates(state);
  body.append(note(platform.value==='ios'?t('iosBody'):t('androidBody'),'warn'));
  actions(body,B('success','systemResult','action primary','success'),
    B('cancelled','systemResult',secondary,'cancelled'),
    B('partial','systemResult',secondary,'partial',items.length<2),
    B('unknown','systemResult',secondary,'unknown'));
}
function renderResult(body) {
  const outcome = state.outcome;
  const label = {success:'resultSuccess',cancelled:'resultCancelled',partial:'resultPartial',unknown:'resultUnknown'}[outcome.kind];
  body.append(note(t(label),outcome.kind==='success'?'keep':'warn'));
  const metrics = node('dl','metrics');
  for (const key of ['success','failed','cancelled','unknown']) {
    const row = node('div');
    row.append(node('dt','',t(key+'Count')),
      node('dd','',String(outcome.items.filter(item=>item.status===key).length)));
    metrics.append(row);
  }
  body.append(metrics);
  if(outcome.kind==='success'||outcome.kind==='partial') body.append(node('p','sub',t('resultSpace')));
  if(outcome.kind==='cancelled') actions(body,B('backReview','reviewAfterCancel','action primary'));
  if(outcome.kind==='unknown') actions(body,B('recovery','recovery','action primary'));
  actions(body,B('done','back',secondary),B('history','history',quiet));
}

const screens={
 welcome:{title:'welcome',body:'welcomeBody',draw:n=>{n.append(illustration());actions(n,B('begin','permission','action primary'));}},
 permission:{title:'permission',body:'permissionBody',draw:n=>renderPermission(n,false)},
 blocked:{title:'blocked',body:'blockedBody',draw:n=>renderPermission(n,true)},
 home:{title:'home',body:'homeBody',draw:renderHome},
 filter:{title:'filter',body:'filterBody',draw:renderFilter},
 swipe:{title:'swipe',body:'swipeBody',draw:renderSwipe},
 decision:{title:'swipe',body:'swipeBody',draw:renderSwipe},
 review:{title:'review',body:'reviewBody',draw:renderReview},
 clear:{title:'clearTitle',body:'clearBody',draw:n=>actions(n,B('clearPrompt','clear','action primary'),B('cancel','back'))},
 confirm:{title:'confirm',body:'confirmBody',draw:n=>{n.append(node('p','review-count',countLabel(candidates(state).length)));actions(n,B('appConfirm','appConfirm','action primary'),B('cancel','back'));}},
 system:{title:'system',draw:renderSystem},
 busy:{title:'busy',body:'busyBody',draw:n=>actions(n,B('interrupt','interrupt',secondary))},
 result:{title:'result',draw:renderResult},
 recovery:{title:'recoveryTitle',body:'recoveryBody',draw:n=>{if(state.feedback==='stillUnknown')n.append(note(t('stillUnknown'),'warn'));actions(n,B('check','check','action primary'),B('done','back'));}},
 history:{title:'history',body:'historyBody',draw:n=>n.append(note(state.outcome?t({success:'resultSuccess',cancelled:'resultCancelled',partial:'resultPartial',unknown:'resultUnknown'}[state.outcome.kind]):t('noHistory')))},
 settings:{title:'settings',body:'settingsBody',draw:n=>actions(n,B('manage','permission','action primary'))}
};

function render(nextState, focusHeading=false, returnKey=null) {
  const active = preview.contains(document.activeElement) ? document.activeElement : null;
  const activeKey = active?.dataset.focusKey;
  const activeAction = active?.dataset.action;
  state=nextState;
  document.documentElement.lang=language.value;
  document.documentElement.dataset.theme=theme.value;
  for(const key of ['preview','language','theme','platform']) byId(key+'-label').textContent=t(key);
  reset.textContent=t('reset');
  reset.disabled=['decision','busy'].includes(state.screen);
  for(const opt of theme.options)opt.textContent=t(opt.value);
  const config=screens[state.screen];
  const isSystem=state.screen==='system';
  const app=node('article',isSystem?'app simulation':'app');
  const bar=node('header','appbar');
  if(!['welcome','home'].includes(state.screen)) {
    const back=B('appBack','back','back',undefined,['busy','decision'].includes(state.screen));
    bar.append(back);
  }
  bar.append(node('strong','brand-text','Gallery Cleaner'));
  const body=node('section','body');
  const intro=node('div','intro');
  const h=node('h1','',t(config.title));
  h.id='screen-title';
  h.tabIndex=-1;
  intro.append(h);
  if(config.body)intro.append(node('p','sub',t(config.body)));
  body.append(intro);
  config.draw(body);
  app.append(bar,body);preview.replaceChildren(app);
  preview.dataset.screen=state.screen;
  const controls = [...preview.querySelectorAll('button:not(:disabled),select:not(:disabled)')];
  const exact = controls.find(control => control.dataset.focusKey === (returnKey || activeKey));
  if (returnKey && exact) {
    exact.focus({preventScroll:true});
  } else if (focusHeading && !['decision','busy'].includes(state.screen)) {
    h.focus({preventScroll:true});
    window.scrollTo(0,0);
  } else if (activeKey && exact) {
    exact.focus({preventScroll:true});
  } else if (activeAction === 'remove') {
    const remaining = controls.find(control => control.dataset.action === 'remove');
    (remaining || h).focus({preventScroll:true});
  }
}

[language,theme,platform].forEach(control=>control.addEventListener('change',()=>render(state)));
reset.addEventListener('click',()=>dispatch('reset'));
render(state);
