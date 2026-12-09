"""Browser tests of the phone web app against a stubbed API: uv run --with pytest --with playwright pytest Tests/Web"""

from pathlib import Path

import pytest
from playwright.sync_api import Route, sync_playwright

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
REPLIES: dict[str, dict] = {}  # a POST path to its fulfill arguments; tests monkeypatch it, default is 200 {'ok': True}


@pytest.fixture
def posts() -> list[tuple[str, dict | bytes]]:
    """The POSTs the page sent: (path, json) for JSON, (path with query, bytes) for anything else."""
    return []


@pytest.fixture
def page(posts: list[tuple[str, dict | bytes]]):
    def serve(route: Route) -> None:
        """Answers the API with the stubs above and every other path from Support/Web."""
        url = route.request.url.removeprefix(BASE).split('#')[0]
        path = url.split('?')[0]
        if route.request.method == 'POST':
            as_json = (route.request.header_value('content-type') or '').startswith('application/json')
            posts.append((path, route.request.post_data_json) if as_json else (url, route.request.post_data_buffer))
            route.fulfill(**REPLIES.get(path, {'json': {'ok': True}}))
        elif path == '/api/home':
            route.fulfill(json=HOME)
        elif path.startswith('/api/'):
            route.fulfill(json=CLAUDE_PANE if 'column=claude' in url else PANE)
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
