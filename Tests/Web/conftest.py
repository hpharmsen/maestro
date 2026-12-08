"""Browser tests of the phone web app against a stubbed API: uv run --with pytest --with playwright pytest Tests/Web"""

from pathlib import Path

import pytest
from playwright.sync_api import Route, sync_playwright

WEB = Path(__file__).parents[2] / 'Support' / 'Web'
BASE = 'http://maestro.test'
REF = {'kind': 'shell', 'index': 0}
PROJECT = {'id': 'p1', 'name': 'Proef', 'state': 'idle', 'panes': [{'ref': REF, 'state': 'idle'}]}
HOME = {'running': [PROJECT], 'active': [], 'inactive': [], 'waiting': [], 'commands': []}
PANE = {'ready': True, 'screen': '$ ls\nREADME.md\n$ ', 'pane': {'project': 'p1', 'pane': REF}, 'paneID': 'id1'}


@pytest.fixture
def posts() -> list[tuple[str, dict]]:
    """The POSTs the page sent, as (path, body)."""
    return []


@pytest.fixture
def page(posts: list[tuple[str, dict]]):
    def serve(route: Route) -> None:
        """Answers the API with the stubs above and every other path from Support/Web."""
        path = route.request.url.removeprefix(BASE).split('?')[0].split('#')[0]
        if route.request.method == 'POST':
            posts.append((path, route.request.post_data_json))
            route.fulfill(json={'ok': True})
        elif path.startswith('/api/'):
            route.fulfill(json=HOME if path == '/api/home' else PANE)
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
