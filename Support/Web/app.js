// The Maestro web app for the phone: one page with hash routes, no framework, no build step.
// Data only ever reaches the page through textContent (KTD13); it asks the Mac for the state (KTD3).
'use strict';

const app = document.getElementById('app');
const offline = document.getElementById('offline');
const HOME_EVERY = 3000, PANE_EVERY = 2000;

let home = null;          // the last answer of /api/home
let failures = 0;         // failed asks in a row; two show 'Mac niet bereikbaar'
let timer = null;
let generation = 0;       // an answer for an older route or ask is dropped
let page = null;          // the skeleton of the page on screen: {key, parts, signatures}
let pending = false;      // a button was tapped; buttons stay off until the next pane answer
const showKeys = new Set(); // panes where HP asked for 'Scherm en toetsen' on a choice, by key
const drafts = new Map(); // text in the input field per pane, kept across asks and 409s
const starting = new Map(); // project id to 'Starten...' or the error of its start
let note = '';            // one line under the input after a send that did not go through

// Elements

/** An element with properties, listeners ('onclick') and children; 'text' sets textContent. */
function el(tag, props = {}, ...children) {
  const node = document.createElement(tag);
  for (const [key, value] of Object.entries(props)) {
    if (key === 'text') node.textContent = value;
    else if (key.startsWith('on')) node.addEventListener(key.slice(2), value);
    else node[key] = value;
  }
  node.append(...present(children));
  return node;
}

/** Leaves out the children that are not there. */
function present(children) {
  return children.filter(child => child !== null && child !== undefined && child !== false);
}

function paneLabel(ref) {
  return `${ref.kind === 'claude' ? 'Claude' : 'Shell'} ${ref.index + 1}`;
}

function paneHash(project, ref) {
  return `#/p/${encodeURIComponent(project)}/${ref.kind}/${ref.index}`;
}

/** The hash of a folder or file in the tab Bestanden; each part of the path is encoded on its own. */
function filesHash(project, path) {
  return `#/p/${encodeURIComponent(project)}/files${path ? '/' + path.split('/').map(encodeURIComponent).join('/') : ''}`;
}

function issueHash(project) {
  return `#/p/${encodeURIComponent(project)}/issue`;
}

function parentPath(path) {
  return path.split('/').slice(0, -1).join('/');
}

function initials(name) {
  return name.split(/[\s_-]+/).filter(Boolean).slice(0, 2).map(word => word[0].toUpperCase()).join('');
}

const noIcon = new Set(); // projects whose icon the Mac does not have, so a redraw does not ask again

/** The project icon, or its initials when the Mac has none. */
function icon(project) {
  const letters = () => el('span', { className: 'icon', text: initials(project.name) });
  if (noIcon.has(project.id)) return letters();
  const image = el('img', { className: 'icon', alt: '', src: `/icons/${encodeURIComponent(project.id)}.png` });
  image.addEventListener('error', () => { noIcon.add(project.id); image.replaceWith(letters()); });
  return image;
}

/** The waiting dot or the busy spinner, like the tile. */
function stateMark(state) {
  if (state === 'waiting') return el('span', { className: 'dot waiting', title: 'Wacht' });
  if (state === 'busy') return el('span', { className: 'spinner', title: 'Bezig' });
  return null;
}

function marks(project) {
  return el('span', { className: 'marks' }, stateMark(project.state),
    project.gitDot ? el('span', { className: `dot git ${project.gitDot}` }) : null);
}

/** The title; with `back` the arrow and the title together are one link, so a tap on the title also goes back. */
function heading(title, back, menu = null) {
  const h1 = el('h1', { text: title });
  return el('div', { className: 'top' },
    back ? el('a', { className: 'back', href: back }, el('span', { className: 'arrow', text: '‹' }), h1) : h1, menu);
}

/** A hamburger button with a list of [label, action] under it; a tap anywhere else closes it. */
function hamburger(items) {
  const list = el('div', { className: 'menu', hidden: true }, ...items.map(([label, action]) =>
    el('button', { type: 'button', text: label, onclick: () => { list.hidden = true; action(); } })));
  return el('div', { className: 'menu-wrap' },
    el('button', { className: 'menu-button', type: 'button', text: '☰', ariaLabel: 'Menu',
      onclick: () => { list.hidden = !list.hidden; } }), list);
}

document.addEventListener('click', event => {
  if (!event.target.closest('.menu-wrap')) app.querySelectorAll('.menu').forEach(list => { list.hidden = true; });
});

function show(...children) {
  app.replaceChildren(...present(children));
}

/** Renders a part again only when its data changed, so a tap or a selection is not lost every two seconds. */
function update(part, data, render) {
  const signature = JSON.stringify(data);
  if (page.signatures[part] === signature) return;
  page.signatures[part] = signature;
  page.parts[part].replaceChildren(...present(render()));
}

// Talking to the Mac

/** GET or POST (JSON, or the bytes of a Blob); a network error or a 5xx throws for a GET, so the ask counts as failed. */
async function api(path, body) {
  const options = body === undefined ? { cache: 'no-store' }
    : body instanceof Blob ? { method: 'POST', headers: { 'Content-Type': 'application/octet-stream' }, body }
    : { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) };
  const response = await fetch(path, options);
  let data = null;
  try { data = await response.json(); } catch (_) { /* an answer without JSON, such as a 409 or a 404 */ }
  if (body === undefined && response.status >= 500) throw new Error(`HTTP ${response.status}`);
  return { status: response.status, ok: response.ok, data };
}

function errorText(result) {
  return (result.data && (result.data.error || result.data.message)) || `Fout ${result.status}`;
}

/** A POST from a button; a network error gives a text instead of throwing. */
async function post(path, body) {
  try { return await api(path, body); } catch (_) { return { status: 0, ok: false, data: { error: 'Mac niet bereikbaar' } }; }
}

async function loadHome() {
  const result = await api('/api/home');
  if (!result.ok) throw new Error(errorText(result));
  home = result.data;
  return home;
}

function findProject(id) {
  return [...home.running, ...home.active].find(project => project.id === id);
}

function projectName(id) {
  const project = [...home.running, ...home.active, ...home.inactive].find(item => item.id === id);
  return project ? project.name : '';
}

// Routes

function route() {
  const parts = location.hash.replace(/^#\/?/, '').split('/').map(decodeURIComponent);
  if (parts[0] === 'janitor') return { name: 'janitor', key: 'janitor' };
  if (parts[0] === 'p' && parts[1]) {
    const index = Number(parts[3]);
    if ((parts[2] === 'claude' || parts[2] === 'shell') && Number.isInteger(index) && index >= 0) {
      return { name: 'pane', project: parts[1], kind: parts[2], index, key: `pane/${parts[1]}/${parts[2]}/${index}` };
    }
    // One key for every path, so another path refills the parts instead of building the page again (KTD11).
    if (parts[2] === 'issue') return { name: 'issue', project: parts[1], key: `issue/${parts[1]}` };
    if (parts[2] === 'files') return { name: 'files', project: parts[1], path: parts.slice(3).join('/'), key: `files/${parts[1]}` };
    return { name: 'project', project: parts[1], key: `project/${parts[1]}` };
  }
  return { name: 'home', key: 'home' };
}

/** Asks for the state of the current route and plans the next ask while the page is visible. */
async function refresh() {
  clearTimeout(timer);
  const ask = ++generation;
  const current = route();
  try {
    await routes[current.name](current, () => ask === generation);
    if (ask === generation) failures = 0;
  } catch (_) {
    if (ask === generation) failures++;
  }
  if (ask !== generation) return;
  // The files route does not ask again (KTD11), so one failure is enough to say so.
  offline.hidden = failures < (current.name === 'files' ? 1 : 2);
  if (current.name === 'files' || document.visibilityState !== 'visible') return;
  timer = setTimeout(refresh, current.name === 'pane' ? PANE_EVERY : HOME_EVERY);
}

const routes = {
  async home(_, fresh) {
    await loadHome();
    if (fresh()) renderHome();
  },
  async janitor(_, fresh) {
    await loadHome();
    if (fresh()) renderJanitor();
  },
  async project(current, fresh) {
    await loadHome();
    if (!fresh()) return;
    const project = findProject(current.project);
    if (project && project.panes.length) {
      // Open on the pane that waits longest, else the first one.
      starting.delete(project.id);
      const waiting = home.waiting.find(item => item.pane.project === project.id);
      location.replace(paneHash(project.id, waiting ? waiting.pane.pane : project.panes[0].ref));
      return;
    }
    renderNotRunning(current.project);
  },
  async pane(current, fresh) {
    const query = `project=${encodeURIComponent(current.project)}&column=${current.kind}&slot=${current.index}${showKeys.has(current.key) ? '&keys=1' : ''}`;
    const [result] = await Promise.all([api(`/api/pane?${query}`), loadHome()]);
    if (!fresh()) return;
    if (!result.ok) {
      // The pane is gone, for example closed on the Mac: back to the project.
      location.replace(`#/p/${encodeURIComponent(current.project)}`);
      return;
    }
    pending = false;
    // The dialog is over once the server gives no keys any more.
    if (!result.data.keys) showKeys.delete(current.key);
    renderPane(current, result.data);
  },
  async issue(current, fresh) {
    await loadHome();
    if (!fresh()) return;
    const project = findProject(current.project);
    // The issue panel is closed on the Mac: back to the project.
    if (!project || !project.issue) { location.replace(`#/p/${encodeURIComponent(current.project)}`); return; }
    renderIssue(current, project);
  },
  /** First the path itself; a folder lists itself, a file (or a gone one) lists the folder it is in. */
  async files(current, fresh) {
    const same = page && page.key === current.key;
    if (same && page.edit) return; // nothing reloads while editing, so the field stays the same element (KTD11)
    if (same && page.path !== current.path) loadingFiles(current.path);
    const [file] = await Promise.all([api(`/api/file?${filesQuery(current.project, current.path)}`), same ? null : loadHome()]);
    if (!fresh()) return;
    const project = findProject(current.project);
    if (!project) { location.replace(`#/p/${encodeURIComponent(current.project)}`); return; }
    const folder = file.ok && file.data.kind === 'dir';
    const dir = folder ? current.path : parentPath(current.path);
    const list = await api(`/api/files?${filesQuery(current.project, dir)}`);
    if (fresh()) renderFiles(current, project, dir, folder ? null : file, list);
  },
};

// Home page

function renderHome() {
  const waiting = home.waiting.map(item => el('a', { className: 'row', href: paneHash(item.pane.project, item.pane.pane) },
    el('span', { className: 'dot waiting' }),
    el('span', { className: 'name', text: item.projectName }),
    el('span', { className: 'note', text: paneLabel(item.pane.pane) })));
  const running = home.running.map(project => el('a', { className: 'row', href: `#/p/${encodeURIComponent(project.id)}` },
    icon(project), el('span', { className: 'name', text: project.name }), marks(project)));
  const active = home.active.map(project => el('button', { className: 'row', type: 'button', onclick: () => start(project.id) },
    icon(project), el('span', { className: 'name', text: project.name }),
    starting.has(project.id) ? el('span', { className: 'note', text: starting.get(project.id) }) : marks(project)));
  const inactive = home.inactive.map(project => el('button', { className: 'row text', type: 'button', onclick: () => start(project.id) },
    el('span', { className: 'name', text: project.name }),
    starting.has(project.id) ? el('span', { className: 'note', text: starting.get(project.id) }) : null));
  const actionable = home.issues.filter(issue => !issue.waiting).length;
  page = null;
  show(heading('Maestro'),
    // The broom of the Janitor tile on the Mac: grey while nothing is open but issues that wait on an outside party.
    el('a', { className: 'row janitor', href: '#/janitor' },
      el('img', { className: `icon${actionable ? '' : ' idle'}`, alt: '', src: 'janitor.svg' }),
      el('span', { className: `name${actionable ? '' : ' muted'}`, text: 'Janitor' }),
      el('span', { className: 'count', text: String(actionable) })),
    waiting.length ? el('h2', { text: 'Wacht op jou' }) : null, ...waiting,
    running.length ? el('h2', { text: 'Claude draait' }) : null, ...running,
    active.length ? el('h2', { text: 'Actief' }) : null, ...active,
    inactive.length ? el('h2', { text: 'Inactief' }) : null, ...inactive,
    notificationsRow());
}

/** Starts a project like a click on its tile; the Mac switches along (R137). */
async function start(id) {
  if (starting.get(id) === 'Starten...') return;
  starting.set(id, 'Starten...');
  renderAfterStart(id);
  const result = await post('/api/start', { project: id });
  if (result.ok) {
    location.hash = `#/p/${encodeURIComponent(id)}`;
  } else {
    starting.set(id, errorText(result));
    renderAfterStart(id);
  }
}

function renderAfterStart(id) {
  const current = route();
  if (current.name === 'home') renderHome();
  else if (current.name === 'project' && current.project === id) renderNotRunning(id);
}

/** A project without panes yet: 'Starten...', the error of its start, or a button to start it. */
function renderNotRunning(id) {
  const name = projectName(id);
  if (!name) { location.replace('#/'); return; }
  const state = starting.get(id);
  page = null;
  show(heading(name, '#/'), state
    ? el('p', { className: state === 'Starten...' ? 'muted' : 'error', text: state })
    : null,
  state === 'Starten...' ? null : el('button', { className: 'start', type: 'button', text: 'Starten', onclick: () => start(id) }));
}

// Project with a pane

/** Builds the page of a pane once; asks only fill its parts, so the input field keeps focus and text. */
function paneSkeleton(current) {
  if (page && page.key === current.key) return page;
  const parts = {
    header: el('div'), tabs: el('nav', { className: 'tabs' }), body: el('div'), working: el('div'),
    choice: el('div', { className: 'choice' }), commands: el('div', { className: 'commands' }),
    keys: el('div', { className: 'keys' }), composer: el('form', { className: 'composer' }), status: el('div', { className: 'status' }),
  };
  const dock = el('div', { className: 'dock' }, parts.choice, parts.commands, parts.keys, parts.composer, parts.status);
  page = { key: current.key, parts, signatures: {} };
  note = '';
  show(el('div', { className: 'pinned' }, parts.header, parts.tabs), parts.body, parts.working, dock);
  return page;
}

function renderPane(current, view) {
  const project = findProject(current.project);
  if (!project) { location.replace(`#/p/${encodeURIComponent(current.project)}`); return; }
  const tab = project.panes.find(pane => pane.ref.kind === current.kind && pane.ref.index === current.index);
  const atBottom = window.innerHeight + window.scrollY >= document.body.scrollHeight - 60;
  paneSkeleton(current);
  const claude = current.kind === 'claude';

  projectTop(project, current);
  update('body', [view.ready, view.keys, view.chat, view.screen, view.links], () => paneBody(claude, view, current.project));
  update('working', [claude && view.ready && tab && tab.state === 'busy'], () =>
    claude && view.ready && tab && tab.state === 'busy' ? [el('div', { className: 'working', text: 'Claude werkt...' })] : []);
  update('choice', [view.choice, view.keys, pending], () => view.choice && !view.keys ? choiceButtons(view, current) : []);
  update('keys', [view.keys, view.paneID, showKeys.has(current.key), pending], () => view.keys ? keyButtons(view, current) : []);
  update('commands', [claude && view.ready ? home.commands : [], pending], () =>
    claude && view.ready ? home.commands.flatMap(command => commandButton(current, command)) : []);
  update('composer', [claude, view.ready, view.keys, view.choice ? view.choice.freeText : null, view.paneID], () => composer(current, view, claude));
  page.parts.status.textContent = note;
  // The view object of the last answer is what the controls send back.
  page.view = view;
  // While typing, iOS has moved the page to show the field above the keyboard; scrolling would push it behind.
  if (atBottom && !page.parts.composer.contains(document.activeElement)) window.scrollTo(0, document.body.scrollHeight);
}

/** The title with the project menu and the tabs: a tab per pane, Issue while the Mac shows an issue, then Bestanden (R170). */
function projectTop(project, current) {
  update('header', [project.name], () => [heading(project.name, '#/', hamburger([
    ['Stoppen', () => projectAction(project, '/api/stop', `${project.name} stoppen?`)],
    ['Afsluiten', () => projectAction(project, '/api/close', `${project.name} afsluiten? De Claude-gesprekken worden gewist.`)],
    ['Naar inactief', () => projectAction(project, '/api/deactivate', `${project.name} naar inactief?`)],
    ['Hernoemen', () => renameProject(project)],
  ]))]);
  const tab = (label, href, isCurrent, mark = null) =>
    el('a', { className: `tab${isCurrent ? ' current' : ''}`, href }, el('span', { text: label }), mark);
  update('tabs', [project.panes, project.issue, current.key], () => [
    ...project.panes.map(pane => tab(paneLabel(pane.ref), paneHash(project.id, pane.ref),
      current.name === 'pane' && pane.ref.kind === current.kind && pane.ref.index === current.index, stateMark(pane.state))),
    project.issue ? tab('Issue', issueHash(project.id), current.name === 'issue') : null,
    tab('Bestanden', filesHash(project.id, ''), current.name === 'files'),
  ]);
}

/** A button of the command bar in its colour from commands.txt, with a separator before it when the bar has one.
    A tap puts the command and a space before the text in the field; only Stuur sends it, so HP sees what goes. */
function commandButton(current, command) {
  const button = el('button', { type: 'button', text: command.title, disabled: pending, onclick: () => {
    const field = page.parts.composer.querySelector('textarea');
    if (!field) return;
    field.value = `${command.command} ${field.value}`;
    drafts.set(current.key, field.value);
    field.focus();
  } });
  if (/^#[0-9a-f]{6}$/i.test(command.color || '')) {
    button.style.background = command.color;
    button.style.color = isLight(command.color) ? '#000' : '#fff';
  }
  return [command.separated ? el('span', { className: 'sep' }) : null, button];
}

/** Same formula as CommandBar.isLight on the Mac: black text on a light colour. */
function isLight(hex) {
  const value = parseInt(hex.slice(1), 16);
  return 0.2126 * (value >> 16 & 255) + 0.7152 * (value >> 8 & 255) + 0.0722 * (value & 255) > 140;
}

/** Chat for Claude, screen text for a shell, or why the pane takes no input yet (R145, R158). */
function paneBody(claude, view, project) {
  if (view.keys) return [el('pre', { className: 'screen', text: view.screen || '' })];
  if (Array.isArray(view.chat)) {
    if (!view.chat.length) return [el('p', { className: 'notice', text: 'Nieuw gesprek' })];
    // A path the server found in Claude's messages links to the file in the tab Bestanden (KTD10).
    const links = new Map((view.links || []).map(link => [link.text, filesHash(project, link.path)]));
    return [el('div', { className: 'chat' }, ...view.chat.map(item => message(item, links)))];
  }
  if (typeof view.screen === 'string') return [el('pre', { className: 'screen', text: view.screen })];
  return claude ? [el('p', { className: 'notice', text: 'Nieuw gesprek' })] : [];
}

function message(item, links) {
  const time = item.time || item.timestamp;
  const date = time ? new Date(time) : null;
  const claude = item.sender === 'claude';
  return el('div', { className: `msg ${claude ? 'claude' : 'hp'}` }, ...(claude ? markdown(item.text || '', links) : [text(item.text || '')]),
    date && !isNaN(date) ? el('span', { className: 'time', text: date.toLocaleTimeString('nl-NL', { hour: '2-digit', minute: '2-digit' }) }) : null);
}

// Markdown of Claude's messages: DOM nodes built with el and text nodes, never HTML (KTD13).

function text(string) {
  return document.createTextNode(string);
}

const TABLE_RULE = /^\s*\|?\s*:?-+:?\s*(\|\s*:?-+:?\s*)*\|?\s*$/;

/** The cells of a table row: the outer pipes off, split on the others. */
function cells(line) {
  return line.trim().replace(/^\|/, '').replace(/\|$/, '').split('|').map(cell => cell.trim());
}

/** Blocks per line: frontmatter, a ``` fence, # to #### headings, a table, > quotes, a --- rule,
    - * 1. list items, a blank line between paragraphs (KTD12). */
function markdown(source, links = new Map()) {
  const nodes = [], lines = source.split('\n');
  let paragraph = [], list = null;
  const flush = () => {
    if (paragraph.length) nodes.push(el('p', {}, ...paragraph.flatMap((line, i) => i ? [el('br'), ...inline(line, links)] : inline(line, links))));
    paragraph = []; list = null;
  };
  const end = lines[0] === '---' ? lines.indexOf('---', 1) : -1;
  if (end > 0) nodes.push(el('pre', { className: 'front', text: lines.slice(1, end).join('\n') }));
  for (let i = end + 1, match; i < lines.length; i++) {
    const line = lines[i];
    if (line.startsWith('```')) {
      flush();
      const code = [];
      while (++i < lines.length && !lines[i].startsWith('```')) code.push(lines[i]);
      nodes.push(el('pre', { text: code.join('\n') }));
    } else if ((match = /^(#{1,4}) (.*)/.exec(line))) {
      flush();
      nodes.push(el(`h${match[1].length + 2}`, {}, ...inline(match[2], links)));
    } else if (line.includes('|') && lines[i + 1]?.includes('|') && TABLE_RULE.test(lines[i + 1])) {
      flush();
      const head = el('tr', {}, ...cells(line).map(cell => el('th', {}, ...inline(cell, links))));
      const rows = [];
      for (i += 2; i < lines.length && lines[i].includes('|'); i++) rows.push(el('tr', {}, ...cells(lines[i]).map(cell => el('td', {}, ...inline(cell, links)))));
      i--;
      // A wide table scrolls within its own block, not the page.
      nodes.push(el('div', { className: 'table', tabIndex: 0, role: 'region', ariaLabel: 'Tabel' },
        el('table', {}, el('thead', {}, head), el('tbody', {}, ...rows))));
    } else if (line.startsWith('>')) {
      flush();
      const quote = [];
      for (; i < lines.length && lines[i].startsWith('>'); i++) quote.push(lines[i].replace(/^> ?/, ''));
      i--;
      nodes.push(el('blockquote', {}, ...markdown(quote.join('\n'), links)));
    } else if (/^(-{3,}|\*{3,}|_{3,})\s*$/.test(line)) {
      flush();
      nodes.push(el('hr'));
    } else if ((match = /^(?:[-*]|(\d+)\.) (.*)/.exec(line))) {
      const tag = match[1] ? 'ol' : 'ul';
      if (!list || list.localName !== tag) { flush(); list = el(tag); nodes.push(list); }
      list.append(el('li', {}, ...inline(match[2], links)));
    } else if (!line.trim()) {
      flush();
    } else {
      list = null;
      paragraph.push(line);
    }
  }
  flush();
  return nodes;
}

const INLINE = /\*\*(.+?)\*\*|`([^`]+)`|\*([^*]+)\*|(?<!\w)_([^_]+)_(?!\w)|\[([^\]]+)\]\((https?:\/\/[^\s)]+)\)/;

/** **bold**, *em* or _em_, `code` and [text](http url) in a line; the rest stays text.
    A code span or loose word whose text is a key in links becomes a link to its hash. */
function inline(line, links = new Map()) {
  const nodes = [];
  for (let match; (match = INLINE.exec(line));) {
    const [all, bold, code, star, under, label, url] = match;
    if (match.index) nodes.push(...words(line.slice(0, match.index), links));
    if (bold) nodes.push(el('strong', {}, ...inline(bold, links)));
    else if (code) nodes.push(links.has(code) ? el('a', { href: links.get(code) }, el('code', { text: code })) : el('code', { text: code }));
    else if (label) nodes.push(el('a', { href: url, target: '_blank', rel: 'noopener' }, ...inline(label)));
    else nodes.push(el('em', {}, ...inline(star || under, links)));
    line = line.slice(match.index + all.length);
  }
  if (line) nodes.push(...words(line, links));
  return nodes;
}

/** Plain text split on whitespace; a word in links, without .,;:!?) at its end, becomes a link. */
function words(string, links) {
  if (!links.size) return [text(string)];
  return string.split(/(\s+)/).filter(Boolean).flatMap(word => {
    const [, core, tail] = /^(.*?)([.,;:!?)]*)$/s.exec(word);
    return links.has(core) ? [el('a', { href: links.get(core), text: core }), tail ? text(tail) : null] : [text(word)];
  });
}

/** The question with a button per option, ticked or not for check boxes, then Volgende, then the way to the screen. */
function choiceButtons(view, current) {
  const choice = view.choice;
  const question = choice.question ? el('div', { className: 'question', text: choice.question }) : null;
  // Where HP is in a dialog of several questions (R164).
  const step = choice.step ? el('div', { className: 'step muted', text: choice.step }) : null;
  const body = { pane: view.pane, paneID: view.paneID, fingerprint: choice.fingerprint };
  const options = choice.labels.map((label, index) => {
    const ticked = choice.checked ? choice.checked[index] : null;
    return el('button', {
      type: 'button', text: `${ticked === null ? '' : `${ticked ? '☑' : '☐'} `}${index + 1}. ${label}`, disabled: pending,
      onclick: () => act('/api/choose', { ...body, index }),
      ...(ticked === null ? {} : { role: 'checkbox', ariaChecked: String(ticked) }),
    });
  });
  const next = choice.checked
    ? el('button', { type: 'button', className: 'next', text: 'Volgende', disabled: pending, onclick: () => act('/api/choose', { ...body, next: true }) })
    : null;
  return [step, question, ...options, next, keysLink('Scherm en toetsen', current, true)];
}

/** A link that shows or hides the screen text with keys of this pane. */
function keysLink(label, current, on) {
  return el('a', { className: 'keyslink', href: '#', text: label, onclick: event => {
    event.preventDefault();
    if (on) showKeys.add(current.key); else showKeys.delete(current.key);
    refresh();
  } });
}

/** The keys of a screen the phone cannot read as an input line or a choice, and Terug when HP came here from a choice. */
function keyButtons(view, current) {
  const keys = [['↑', 'up'], ['↓', 'down'], ['←', 'left'], ['→', 'right'], ['Spatie', 'space'], ['Enter', 'enter'], ['Esc', 'esc'], ['Tab', 'tab'],
    ...Array.from({ length: 9 }, (_, i) => [String(i + 1), String(i + 1)])];
  return [...keys.map(([label, key]) => el('button', {
    type: 'button', text: label, disabled: pending, onclick: () => act('/api/keys', { pane: view.pane, paneID: view.paneID, key }),
  })), showKeys.has(current.key) ? keysLink('Terug', current, false) : null];
}

/** The input field: text for Claude ('Antwoord als tekst' with a choice on screen, R148), a command line for a shell. */
function composer(current, view, claude) {
  // The review of several questions takes no text (R168).
  if (!view.ready || view.choice?.freeText === false) return [];
  const label = claude ? (view.choice ? 'Antwoord als tekst' : 'Bericht aan Claude') : 'Commando';
  const field = claude
    ? el('textarea', { rows: 2, placeholder: label, ariaLabel: label, value: drafts.get(current.key) || '' })
    : el('input', { type: 'text', placeholder: label, ariaLabel: label, value: drafts.get(current.key) || '',
        autocapitalize: 'off', autocomplete: 'off', spellcheck: false });
  field.addEventListener('input', () => drafts.set(current.key, field.value));
  const button = el('button', { type: 'submit', text: 'Stuur' });
  const form = page.parts.composer;
  form.onsubmit = event => {
    event.preventDefault();
    // An empty field sends only Enter to a Claude without an open choice, for what stands ready on its prompt.
    const text = field.value.trim() ? field.value : '';
    if (text || (claude && !page.view.choice)) send(current, page.view, text, true, field);
  };
  return [claude && !view.choice ? attach(current, view) : null, field, button];
}

/** The + before the field: the chosen file goes to the Mac at once and lands on the prompt of the pane. */
function attach(current, view) {
  const input = el('input', { type: 'file' });
  input.addEventListener('change', () => {
    const file = input.files[0];
    if (!file || pending) return;
    input.value = '';
    const place = { project: current.project, column: current.kind, slot: current.index, paneID: view.paneID, name: file.name };
    const query = Object.entries(place).map(([key, value]) => `${key}=${encodeURIComponent(value)}`).join('&');
    flash('Bestand sturen...', false);
    act(`/api/upload?${query}`, file, () => flash('Staat klaar bij Claude', false));
  });
  return el('label', { className: 'attach', text: '+', ariaLabel: 'Bijlage' }, input);
}

/** Sends text or a command to the pane with the fingerprint of the choice it showed, with Enter when `submit`;
    `field` is emptied when it went. */
function send(current, view, text, submit, field = null) {
  const body = { pane: view.pane, paneID: view.paneID, fingerprint: view.choice ? view.choice.fingerprint : null, text, submit };
  act('/api/send', body, () => {
    if (!field) return;
    drafts.delete(current.key);
    field.value = '';
  });
}

/** A POST for the pane on screen; a 409 asks again at once and leaves the text where it was (R154). */
async function act(path, body, done = () => {}) {
  if (pending) return;
  pending = true;
  note = '';
  clearTimeout(timer);
  generation++;
  app.querySelectorAll('.dock button').forEach(button => { button.disabled = true; });
  const result = await post(path, body);
  if (result.ok) {
    done();
  } else {
    pending = false;
    flash(result.status === 409 ? 'Veranderd op de Mac, niet verstuurd' : errorText(result));
  }
  // The buttons were turned off by hand; the next answer draws them again.
  if (page) ['choice', 'commands', 'keys', 'composer'].forEach(part => delete page.signatures[part]);
  refresh();
}

/** The line under the field for six seconds, unless another one took its place; in red when it is an error. */
function flash(line, error = true) {
  note = line;
  const status = page.parts.status;
  status.textContent = line;
  status.classList.toggle('error', error);
  setTimeout(() => { if (note === line) { note = ''; status.textContent = ''; } }, 6000);
}

/** Stops, closes or deactivates a project after a yes, and goes to the home page when it worked. */
async function projectAction(project, path, question) {
  if (!confirm(question)) return;
  const result = await post(path, { project: project.id });
  if (result.ok) location.hash = '#/';
  else alert(errorText(result));
}

async function renameProject(project) {
  const name = (prompt('Nieuwe naam', project.name) || '').trim();
  if (!name || name === project.name) return;
  const result = await post('/api/rename', { project: project.id, name });
  if (result.ok) refresh();
  else alert(errorText(result));
}

// Issue

/** The tab Issue: the frame is built once per issue, so an ask of /api/home does not load it again. */
function renderIssue(current, project) {
  if (!page || page.key !== current.key) {
    const parts = { header: el('div'), tabs: el('nav', { className: 'tabs' }), frame: el('div') };
    page = { key: current.key, parts, signatures: {} };
    show(el('div', { className: 'pinned' }, parts.header, parts.tabs), parts.frame);
  }
  projectTop(project, current);
  update('frame', [project.issue], () => [el('iframe', { className: 'issue-frame', title: `Issue ${project.issue}`,
    src: `/api/janitor/issue?project=${encodeURIComponent(project.id)}` })]);
}

// Files (R170 to R179, R185)

function filesQuery(project, path) {
  return `project=${encodeURIComponent(project)}&path=${encodeURIComponent(path)}`;
}

/** Builds the files page once: the pinned header and tabs, the breadcrumbs, then the list and the file side by side. */
function filesSkeleton(current) {
  if (page && page.key === current.key) return page;
  const parts = {
    header: el('div'), tabs: el('nav', { className: 'tabs' }), crumbs: el('nav', { className: 'crumbs' }),
    bar: el('div', { className: 'bar' }), status: el('div', { className: 'status' }),
    list: el('div', { className: 'list' }), body: el('div', { className: 'file' }),
  };
  const files = el('div', { className: 'files' }, parts.list, parts.body);
  // `edit` is set while the file is in the editor: {field, hash, busy, ask, target}.
  page = { key: current.key, parts, signatures: {}, files, path: null, dir: null, dirs: new Set(), file: null, edit: null };
  note = '';
  show(el('div', { className: 'pinned' }, parts.header, parts.tabs, parts.crumbs, parts.bar, parts.status), files);
  return page;
}

/** 'Laden...' for the file, and for the list too unless the new path is a file in the folder on screen. */
function loadingFiles(path) {
  const parts = parentPath(path) === page.dir && !page.dirs.has(path) ? ['body'] : ['body', 'list'];
  for (const part of parts) {
    delete page.signatures[part];
    page.parts[part].replaceChildren(el('p', { className: 'muted', text: 'Laden...' }));
  }
}

/** `file` is null when the path is a folder; on a narrow screen an open file takes the place of the list. */
function renderFiles(current, project, dir, file, list) {
  filesSkeleton(current);
  page.path = current.path;
  page.project = project;
  page.file = file;
  page.dir = dir;
  page.dirs = new Set(list.ok ? list.data.entries.filter(item => item.kind === 'dir').map(item => [dir, item.name].filter(Boolean).join('/')) : []);
  page.files.classList.toggle('open', file !== null);
  projectTop(project, current);
  update('crumbs', [project.name, current.path], () => crumbs(project, current.path));
  update('list', [list, current.path], () => entries(project, dir, list, current.path));
  drawFile();
}

/** The bar in the pinned header and the file; while editing the field is left alone. */
function drawFile() {
  const { project, path, file, edit } = page;
  update('bar', [file, edit && [edit.busy, edit.ask]], fileBar);
  if (!edit) update('body', [file], () => file ? fileView(project, path, file) : [el('p', { className: 'muted', text: 'Kies een bestand' })]);
}

/** Bewerken, or Opslaan and Annuleren, or the question of a conflict or of discarding (R180 to R182). */
function fileBar() {
  const { file, edit } = page;
  const button = (label, onclick, primary = false) =>
    el('button', { type: 'button', text: label, className: primary ? 'primary' : '', disabled: Boolean(edit?.busy), onclick });
  if (edit?.ask === 'conflict') {
    return [el('span', { text: 'Veranderd op de Mac' }), button('Overschrijven', () => save(true), true), button('Herladen', reload)];
  }
  if (edit?.ask === 'discard') {
    return [el('span', { text: 'Wijzigingen weggooien?' }), button('Weggooien', discard),
      button('Doorgaan', () => { edit.ask = edit.target = null; drawFile(); }, true)];
  }
  if (edit) return [button('Opslaan', () => save(false), true), button('Annuleren', () => dirty() ? ask('discard') : stopEdit())];
  if (!file?.ok || !['markdown', 'text'].includes(file.data.kind)) return [];
  return [file.data.editable ? button('Bewerken', startEdit, true) : el('span', { className: 'muted', text: 'Gemengde regeleindes, bewerk op de Mac' })];
}

/** The raw text in a field; the value is set and sent back by script, so the closing line end stays (KTD8). */
function startEdit() {
  const field = el('textarea', { className: 'editor', value: page.file.data.text, spellcheck: false, autocapitalize: 'off',
    autocomplete: 'off', ariaLabel: page.path });
  field.setAttribute('autocorrect', 'off');
  page.edit = { field, hash: location.hash, busy: false, ask: null, target: null };
  delete page.signatures.body;
  page.parts.body.replaceChildren(field);
  drawFile();
}

function dirty() {
  return Boolean(page?.edit) && page.edit.field.value !== page.file.data.text;
}

function ask(question) {
  page.edit.ask = question;
  drawFile();
}

function stopEdit() {
  page.edit = null;
  drawFile();
}

/** Back to the view, then to where HP was going when that is why he was asked. */
function discard() {
  const target = page.edit.target;
  stopEdit();
  if (target) location.hash = target;
}

function reload() {
  page.edit = null;
  refresh();
}

/** Saves with the version it read; a 409 with `changed` asks overwrite or reload, another error keeps the text (R181). */
async function save(force) {
  const edit = page.edit;
  if (edit.busy) return;
  edit.busy = true;
  edit.ask = null;
  drawFile();
  const { project, path, file } = page, text = edit.field.value;
  const result = await post('/api/file/save', { project: project.id, path, text, version: file.data.version, force });
  edit.busy = false;
  if (page?.edit !== edit) return;
  if (result.ok) {
    page.file = { ...file, data: { ...file.data, text, version: result.data.version } };
    page.edit = null;
  } else if (result.status === 409 && result.data?.changed) {
    edit.ask = 'conflict';
  } else {
    flash(errorText(result));
  }
  drawFile();
}

/** Project / folder / file: every part but the last goes back to that folder. */
function crumbs(project, path) {
  const names = path ? path.split('/') : [];
  const links = [project.name, ...names].map((name, i, all) => i === all.length - 1
    ? el('span', { text: name })
    : el('a', { href: filesHash(project.id, names.slice(0, i).join('/')), text: name }));
  return links.flatMap((link, i) => i ? [text(' / '), link] : [link]);
}

/** A row per entry as the Mac sorted them; an 'other' file is grey and no link (R178). */
function entries(project, dir, list, open) {
  if (!list.ok) return [el('p', { className: 'error', text: errorText(list) })];
  if (list.data.error) return [el('p', { className: 'error', text: list.data.error })];
  if (!list.data.entries.length) return [el('p', { className: 'muted', text: 'Lege map' })];
  return list.data.entries.map(item => {
    const path = [dir, item.name].filter(Boolean).join('/');
    const name = el('span', { className: 'name', text: item.name });
    if (item.kind === 'other') return el('span', { className: 'entry other' }, name);
    return el('a', { className: `entry ${item.kind}${path === open ? ' current' : ''}`, href: filesHash(project.id, path) }, name);
  });
}

/** Markdown formatted, other text as is, a PDF as an image per page (KTD4), an image as an image. */
function fileView(project, path, file) {
  if (file.status === 404) {
    return [el('p', { className: 'notice' }, text('Bestand bestaat niet meer. '),
      el('a', { href: filesHash(project.id, parentPath(path)), text: 'Naar de map' }))];
  }
  if (file.status === 413) return [el('p', { className: 'notice', text: 'Te groot om te tonen' })];
  if (!file.ok) return [el('p', { className: 'notice error', text: errorText(file) })];
  const data = file.data, query = filesQuery(project.id, path);
  if (data.kind === 'markdown') return [el('div', { className: 'doc' }, ...markdown(data.text))];
  if (data.kind === 'text') return [el('pre', { className: 'plain', text: data.text })];
  if (data.kind === 'image') return [el('img', { className: 'picture', alt: path, src: `/api/image?${query}` })];
  // The size of an A4 page holds the place until a page loads, so the lazy pages below do not all load at once.
  return [el('div', { className: 'pages' }, ...Array.from({ length: data.pages }, (_, i) => el('img', {
    loading: 'lazy', alt: `Pagina ${i + 1}`, width: 1200, height: 1697, src: `/api/pdf?${query}&page=${i + 1}`,
  })))];
}

// Notifications

const standalone = navigator.standalone === true || matchMedia('(display-mode: standalone)').matches;
const canPush = standalone && 'serviceWorker' in navigator && 'PushManager' in window && 'Notification' in window;

/** The four states of notifications: not on the home screen, not asked yet (a button), allowed, refused. */
function notificationsRow() {
  if (!canPush) return el('p', { className: 'muted', text: 'Voeg Maestro toe aan het beginscherm voor meldingen' });
  if (Notification.permission === 'granted') return el('p', { className: 'muted', text: 'Meldingen staan aan' });
  if (Notification.permission === 'denied') return el('p', { className: 'muted', text: 'Meldingen staan uit in iOS-instellingen' });
  return el('button', { className: 'start', type: 'button', text: 'Meldingen aan', onclick: enableNotifications });
}

async function enableNotifications() {
  // iOS asks only from a tap, so this runs straight from the button.
  if (await Notification.requestPermission() === 'granted') await subscribe();
  if (route().name === 'home' && home) renderHome();
}

/** Subscribes, or takes the existing subscription, and sends it to the Mac, which keeps it up to date (R152). */
async function subscribe() {
  try {
    const registration = await navigator.serviceWorker.ready;
    let subscription = await registration.pushManager.getSubscription();
    if (!subscription) {
      const result = await api('/api/push/key');
      if (!result.ok) throw new Error(errorText(result));
      const key = Uint8Array.from(atob(result.data.key), char => char.charCodeAt(0));
      subscription = await registration.pushManager.subscribe({ userVisibleOnly: true, applicationServerKey: key });
    }
    const sent = await post('/api/push/subscribe', subscription.toJSON());
    if (!sent.ok) throw new Error(errorText(sent));
  } catch (error) {
    alert(`Meldingen aanzetten lukte niet: ${error.message}`);
  }
}

if (canPush) {
  navigator.serviceWorker.register('sw.js');
  // A tap on a notification while the app is open: the service worker tells where to go.
  navigator.serviceWorker.addEventListener('message', event => {
    if (event.data && typeof event.data.url === 'string') location.hash = new URL(event.data.url, location.href).hash;
  });
  if (Notification.permission === 'granted') subscribe();
}

// Janitor

const opening = new Set(); // issues that are being opened or closed

function renderJanitor() {
  // The groups of the Janitor page on the Mac; one that waits on an outside party goes to the last, whatever its source.
  const actionable = home.issues.filter(issue => !issue.waiting);
  const waiting = home.issues.filter(issue => issue.waiting);
  page = null;
  show(heading('Janitor', '#/'),
    home.issues.length ? null : el('p', { className: 'muted', text: 'Er staat niets open.' }),
    ...group('Fouten', 'errors', actionable.filter(issue => !issue.security), 'Geen fouten open'),
    ...group('Security', 'security', actionable.filter(issue => issue.security), 'Geen security-issues open'),
    ...(waiting.length ? group('Wacht op extern', 'external', waiting) : []));
}

function group(title, kind, issues, empty) {
  return [
    el('div', { className: `group-title ${kind}` }, el('strong', { text: title }), el('span', { className: 'muted', text: String(issues.length) })),
    ...(issues.length ? issues.map(issueRow) : [el('p', { className: 'muted', text: empty })]),
  ];
}

/** Like a row on the Mac: number, severity, place, status, time and close button, then what is wrong and what to do. */
function issueRow(issue) {
  const busy = opening.has(issue.id);
  return el('div', { className: `issue${busy ? ' busy' : ''}` },
    el('button', { className: 'open', type: 'button', disabled: busy, onclick: () => openIssue(issue) },
      el('div', { className: 'facts' },
        el('span', { className: 'number', text: `#${issue.id}` }),
        issue.severity ? el('span', { className: `severity ${issue.severity}`, text: issue.severity.toUpperCase() }) : null,
        // A path loses its start when it does not fit, like on the Mac; the bdi keeps its own order.
        el('span', { className: `place${issue.security ? ' path' : ''}` }, el('bdi', { text: issue.place })),
        el('span', { className: `status${issue.status === 'awaiting-user' ? ' waiting' : ''}`, text: issue.status }),
        el('span', { className: 'updated', text: issue.updated })),
      el('div', { className: 'description', text: issue.description }),
      issue.action ? el('div', { className: 'action' }, el('span', { text: '→' }), el('span', { text: issue.action })) : null),
    busy ? el('span', { className: 'close' }, el('span', { className: 'spinner' }))
      : el('button', { className: 'close', type: 'button', text: '⊗', ariaLabel: `Issue ${issue.id} sluiten`,
        onclick: () => closeIssue(issue) }));
}

/** Closes the issue in Janitor after a yes, like the cross on the Mac, and shows the list without it (R97). */
async function closeIssue(issue) {
  if (!confirm(`Issue #${issue.id} sluiten?`)) return;
  opening.add(issue.id);
  renderJanitor();
  const result = await post('/api/janitor/close', { issue: issue.id });
  opening.delete(issue.id);
  if (!result.ok) alert(errorText(result));
  refresh();
}

/** Opens the issue like the Mac, with '/janitor <nr> ' ready in the Claude pane, and shows the tab Issue (R156). */
async function openIssue(issue) {
  opening.add(issue.id);
  renderJanitor();
  const result = await post('/api/janitor/open', { issue: issue.id });
  opening.delete(issue.id);
  const place = result.data;
  if (result.ok && place && place.project) {
    location.hash = issueHash(place.project);
  } else {
    renderJanitor();
    alert(errorText(result));
  }
}

// Start

window.addEventListener('hashchange', () => {
  // Leaving the editor with changes: back to the file, and ask first (R182).
  if (page?.edit && location.hash !== page.edit.hash) {
    if (dirty()) {
      page.edit.target = location.hash;
      location.replace(page.edit.hash);
      ask('discard');
      return;
    }
    page.edit = null;
  }
  // Another path in the tab Bestanden refills the page that is there.
  if (page && page.key === route().key) { if (route().name === 'files') refresh(); return; }
  page = null;
  pending = false;
  show(el('p', { className: 'muted', text: 'Laden...' }));
  refresh();
});
window.addEventListener('beforeunload', event => { if (dirty()) event.preventDefault(); });
document.addEventListener('visibilitychange', () => {
  if (document.visibilityState === 'visible') refresh();
  else clearTimeout(timer);
});
refresh();
