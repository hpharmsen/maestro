"""Browser tests of the phone web app against a stubbed API: uv run --with pytest --with playwright pytest Tests/Web"""

from collections.abc import Callable
from pathlib import Path
from urllib.parse import parse_qs, urlsplit

import pytest
from playwright.sync_api import Page, Route, sync_playwright

WEB = Path(__file__).parents[2] / 'Support' / 'Web'
BASE = 'http://maestro.test'
REF = {'kind': 'shell', 'index': 0}
CLAUDE_REF = {'kind': 'claude', 'index': 0}
PROJECT = {
    'id': 'p1',
    'name': 'Proef',
    'state': 'idle',
    'panes': [{'ref': REF, 'state': 'idle'}, {'ref': CLAUDE_REF, 'state': 'idle'}],
}
HOME = {'running': [PROJECT], 'active': [], 'inactive': [], 'waiting': [], 'issues': [], 'commands': []}
PANE = {'ready': True, 'screen': '$ ls\nREADME.md\n$ ', 'pane': {'project': 'p1', 'pane': REF}, 'paneID': 'id1'}
CLAUDE_PANE = {'ready': True, 'chat': [], 'pane': {'project': 'p1', 'pane': CLAUDE_REF}, 'paneID': 'id2'}
# The answer of /api/pane?keys=1 for a Claude pane: the screen text and the keys; tests monkeypatch it.
CLAUDE_KEYS_PANE = {
    'keys': True,
    'ready': False,
    'screen': 'Do you trust this folder?\n> 1. Yes, I trust this folder\n  2. No, exit',
    'pane': {'project': 'p1', 'pane': CLAUDE_REF},
    'paneID': 'id2',
}
ISSUE_HTML = '<!doctype html><html><head><base target="_blank"></head><body><h1>Issue 12</h1></body></html>'
REPLIES: dict[str, dict] = {}  # a POST path to its fulfill arguments; tests monkeypatch it, default is 200 {'ok': True}


def entry(name: str, kind: str, size: int = 10) -> dict:
    return {'name': name, 'kind': kind, 'size': size}


# The project folder for /api/files and /api/file; tests monkeypatch both with setitem.
DIRS: dict[str, dict] = {  # a folder path ('' is the root) to the JSON of /api/files
    '': {
        'path': '',
        'entries': [
            entry('docs', 'dir'),
            entry('Sources', 'dir'),
            entry('README.md', 'markdown'),
            entry('notes.txt', 'text'),
            entry('plan.pdf', 'pdf'),
            entry('logo.png', 'image'),
            entry('app.bin', 'other'),
            entry('big.log', 'large'),
        ],
    },
    'docs': {'path': 'docs', 'entries': [entry('plan.md', 'markdown'), entry('notes.md', 'markdown')]},
    'Sources': {'path': 'Sources', 'entries': []},
}
FILES: dict[str, dict] = {  # a file path to the fulfill arguments of /api/file; a path in DIRS answers kind dir
    'README.md': {
        'json': {'path': 'README.md', 'kind': 'markdown', 'text': '# Proef\n', 'version': 'v1', 'editable': True}
    },
    'notes.txt': {
        'json': {'path': 'notes.txt', 'kind': 'text', 'text': 'een\ntwee\n', 'version': 'v1', 'editable': True}
    },
    'plan.pdf': {'json': {'path': 'plan.pdf', 'kind': 'pdf', 'pages': 3}},
    'logo.png': {'json': {'path': 'logo.png', 'kind': 'image'}},
    'app.bin': {'status': 422, 'json': {'error': 'Geen tekst'}},
    'big.log': {'status': 413, 'json': {'error': 'Te groot'}},
    'docs/plan.md': {
        'json': {'path': 'docs/plan.md', 'kind': 'markdown', 'text': '## Plan\n', 'version': 'v1', 'editable': True}
    },
    'docs/notes.md': {
        'json': {
            'path': 'docs/notes.md',
            'kind': 'markdown',
            'text': '## Notities\n',
            'version': 'v1',
            'editable': True,
        }
    },
}
PNG = bytes.fromhex(
    '89504e470d0a1a0a0000000d4948445200000001000000010806000000'
    '1f15c4890000000d49444154789c6360000002000154a24f5d0000000049454e44ae426082'
)


def until(page: Page, check: Callable[[], bool], timeout: int = 5000) -> None:
    """Waits until `check` holds for something the page does outside the DOM, such as a request it makes."""
    for _ in range(timeout // 50):
        if check():
            return
        page.wait_for_timeout(50)
    assert check(), 'not within the timeout'


def files_api(path: str, query: dict[str, str]) -> dict:
    """The fulfill arguments for the file routes of the stubbed project folder."""
    name = query.get('path', '')
    if path == '/api/files':
        return {'json': DIRS[name]} if name in DIRS else {'status': 404}
    if path == '/api/file':
        if name in DIRS:
            return {'json': {'path': name, 'kind': 'dir'}}
        return FILES.get(name, {'status': 404})
    return {'body': PNG, 'content_type': 'image/png'}  # /api/image and /api/pdf


@pytest.fixture
def posts() -> list[tuple[str, dict | bytes]]:
    """The POSTs the page sent: (path, json) for JSON, (path with query, bytes) for anything else."""
    return []


@pytest.fixture
def gets() -> list[str]:
    """The API GETs the page made, as path with query."""
    return []


@pytest.fixture
def page(posts: list[tuple[str, dict | bytes]], gets: list[str]):
    def serve(route: Route) -> None:
        """Answers the API with the stubs above and every other path from Support/Web."""
        url = route.request.url.removeprefix(BASE).split('#')[0]
        path = url.split('?')[0]
        if route.request.method == 'GET' and path.startswith('/api/'):
            gets.append(url)
        if route.request.method == 'POST':
            as_json = (route.request.header_value('content-type') or '').startswith('application/json')
            posts.append((path, route.request.post_data_json) if as_json else (url, route.request.post_data_buffer))
            route.fulfill(**REPLIES.get(path, {'json': {'ok': True}}))
        elif path == '/api/home':
            route.fulfill(json=HOME)
        elif path in ('/api/files', '/api/file', '/api/image', '/api/pdf'):
            query = {key: value[0] for key, value in parse_qs(urlsplit(url).query, keep_blank_values=True).items()}
            route.fulfill(**files_api(path, query))
        elif path == '/api/janitor/issue':
            route.fulfill(body=ISSUE_HTML, content_type='text/html')
        elif path.startswith('/api/'):
            claude = CLAUDE_KEYS_PANE if 'keys=1' in url else CLAUDE_PANE
            route.fulfill(json=claude if 'column=claude' in url else PANE)
        elif (file := WEB / (path.lstrip('/') or 'index.html')).is_file():
            route.fulfill(path=file)
        else:
            route.fulfill(status=404)

    with sync_playwright() as p:
        browser = p.chromium.launch(channel='chrome')
        page = browser.new_page(viewport={'width': 390, 'height': 700}, is_mobile=True, has_touch=True)
        page.set_default_timeout(5000)
        page.route(f'{BASE}/**', serve)
        # Counts the scrolls the app makes itself.
        page.add_init_script(
            'window.scrolls = 0; const to = window.scrollTo.bind(window);'
            'window.scrollTo = (...args) => { window.scrolls++; to(...args); };'
        )
        yield page
        browser.close()
