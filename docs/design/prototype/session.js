"use strict";

globalThis.GalleryDemo = (() => {
  const photos = Object.freeze([
    { id: 'cove-a', album: 'camera', day: 7, favorite: false },
    { id: 'cove-b', album: 'camera', day: 6, favorite: false },
    { id: 'cove-g', album: 'camera', day: 5, favorite: false },
    { id: 'cove-c', album: 'camera', day: 5, favorite: true },
    { id: 'cove-d', album: 'camera', day: 4, favorite: null },
    { id: 'cove-e', album: 'other', day: 3, favorite: false },
    { id: 'cove-f', album: 'other', day: 2, favorite: false },
  ].map((photo, index) => Object.freeze({ ...photo, number: index + 1 })));

  function start() {
    return { screen: 'welcome', permission: null, album: 'all', date: 'all',
      ids: [], cursor: 0, decisions: [], removed: [], pausedScreen: null,
      operation: null, outcome: null, checks: 0, requests: 0, feedback: null };
  }

  function matches(state) {
    return photos.filter(photo =>
      (state.permission === 'full' ||
        (state.permission === 'limited' && ['cove-a','cove-b','cove-g'].includes(photo.id))) &&
      (state.album === 'all' || state.album === photo.album) &&
      (state.date === 'all' || photo.day >= 5));
  }

  function currentPhoto(state) {
    return photos.find(photo => photo.id === state.ids[state.cursor]);
  }

  function candidates(state) {
    return state.decisions
      .filter(entry => entry.decision === 'candidate' && !state.removed.includes(entry.id))
      .map(entry => photos.find(photo => photo.id === entry.id))
      .filter(photo => photo?.favorite === false);
  }

  function unresolved(state) {
    return state.operation?.status === 'pending' ||
      Boolean(state.outcome?.items.some(item => item.status === 'unknown'));
  }

  function apply(state, action, value) {
    const screen = state.screen;
    const move = (next, fields = {}) => ({ ...state, screen: next, feedback: null, ...fields });
    const safePause = () => move('home', { pausedScreen: screen });
    if (action === 'reset') return start();
    if (action === 'settings' && screen === 'home') return move('settings');
    if (action === 'history' && ['home','result'].includes(screen)) return move('history');
    if (action === 'permission' && ['welcome','blocked','settings'].includes(screen)) return move('permission');
    if (action === 'grant' && screen === 'permission' && ['full','limited','denied'].includes(value)) {
      return move(value === 'denied' ? 'blocked' : 'home', { permission: value });
    }
    if (action === 'new' && screen === 'home' && !unresolved(state)) {
      return state.permission === 'full' || state.permission === 'limited'
        ? move('filter') : move('permission');
    }
    if (action === 'filter' && screen === 'filter' &&
        ((value.key === 'album' && ['all','camera','other'].includes(value.option)) ||
         (value.key === 'date' && ['all','recent'].includes(value.option)))) {
      return move('filter', { [value.key]: value.option });
    }
    if (action === 'begin' && screen === 'filter' && !unresolved(state)) {
      const ids = matches(state).map(photo => photo.id);
      return ids.length
        ? move('swipe', { ids, cursor: 0, decisions: [], removed: [], pausedScreen: null, outcome: null, operation: null, checks: 0 })
        : move('filter', { feedback: 'empty' });
    }
    if (action === 'decide' && screen === 'swipe' && !unresolved(state) && ['keep','candidate'].includes(value)) {
      const photo = currentPhoto(state);
      if (!photo) return state;
      if (value === 'candidate' && photo.favorite !== false) return move('swipe', { feedback: 'protected' });
      return move('decision', { decisions: [...state.decisions, { id: photo.id, decision: value, cursor: state.cursor }],
        removed: state.removed.filter(id => id !== photo.id), cursor: state.cursor + 1, feedback: value });
    }
    if (action === 'decisionReady' && screen === 'decision') {
      return move(state.cursor < state.ids.length ? 'swipe' : 'review', { feedback: state.feedback });
    }
    if (action === 'snapBack' && screen === 'swipe') return move('swipe', { feedback: 'snapBack' });
    if (action === 'undo' && ['swipe','review'].includes(screen) && state.decisions.length && !unresolved(state)) {
      const last = state.decisions.at(-1);
      return move('swipe', { cursor: last.cursor, decisions: state.decisions.slice(0, -1),
        removed: state.removed.filter(id => id !== last.id), feedback: 'undone' });
    }
    if (action === 'review' && screen === 'swipe' && !unresolved(state)) return move('review');
    if (action === 'remove' && screen === 'review' && candidates(state).some(photo => photo.id === value)) {
      return move('review', { removed: [...state.removed, value] });
    }
    if (action === 'clearPrompt' && screen === 'review' && candidates(state).length) return move('clear');
    if (action === 'clear' && screen === 'clear') {
      return move('review', { removed: [...new Set([...state.removed, ...candidates(state).map(photo => photo.id)])] });
    }
    if (action === 'confirmPrompt' && screen === 'review' && !unresolved(state) && candidates(state).length) return move('confirm');
    if (action === 'appConfirm' && screen === 'confirm' && !unresolved(state) && candidates(state).length) return move('system', { requests: state.requests + 1 });
    if (action === 'systemResult' && screen === 'system' && !unresolved(state) &&
        ['success','cancelled','partial','unknown'].includes(value)) {
      const ids = candidates(state).map(photo => photo.id);
      if (!ids.length || (value === 'partial' && ids.length < 2)) return state;
      const items = ids.map((id, index) => ({ id, status: value === 'partial'
        ? (index === 0 ? 'success' : 'failed') : value }));
      const outcome = { kind: value, items };
      if (value === 'cancelled') return move('result', { outcome, operation: null });
      return move('busy', { operation: { status: 'pending', outcome }, checks: 0 });
    }
    if (action === 'settle' && screen === 'busy' && state.operation?.status === 'pending') {
      return move('result', { outcome: state.operation.outcome, operation: null });
    }
    if (action === 'interrupt' && screen === 'busy' && state.operation?.status === 'pending') {
      const items = state.operation.outcome.items.map(item => ({ id: item.id, status: 'unknown' }));
      return move('recovery', { outcome: { kind: 'unknown', items }, operation: null });
    }
    if (action === 'recovery' && ['result','home'].includes(screen) && state.outcome?.kind === 'unknown') return move('recovery');
    if (action === 'check' && screen === 'recovery' && unresolved(state)) {
      return move('recovery', { checks: state.checks + 1, feedback: 'stillUnknown' });
    }
    if (action === 'reviewAfterCancel' && screen === 'result' && state.outcome?.kind === 'cancelled') {
      return move('review', { outcome: null });
    }
    if (action === 'pause' && ['swipe','review'].includes(screen)) return safePause();
    if (action === 'resume' && screen === 'home' && state.pausedScreen && !unresolved(state)) {
      return state.permission === 'full' || state.permission === 'limited'
        ? move(state.pausedScreen, { pausedScreen: null }) : move('permission');
    }
    if (action === 'back') {
      if (screen === 'swipe') return safePause();
      if (screen === 'review') return currentPhoto(state) ? move('swipe') : safePause();
      if (screen === 'clear' || screen === 'confirm') return move('review');
      if (screen === 'system') return apply(state, 'systemResult', 'cancelled');
      if (screen === 'busy' || screen === 'decision') return state;
      if (screen === 'permission' || screen === 'blocked') return move('welcome');
      if (['filter','result','recovery','history','settings'].includes(screen)) return move('home');
    }
    return state;
  }

  function swipeAction(dx, dy, durationMs, width) {
    if (width <= 0 || Math.abs(dx) <= Math.abs(dy)) return null;
    const fraction = Math.abs(dx) / width;
    const velocity = Math.abs(dx) * 1000 / Math.max(durationMs, 1);
    if (fraction < .25 && (fraction < .1 || velocity < 800)) return null;
    return dx > 0 ? 'keep' : 'candidate';
  }

  return Object.freeze({ start, apply, matches, candidates, currentPhoto, unresolved, swipeAction });
})();
