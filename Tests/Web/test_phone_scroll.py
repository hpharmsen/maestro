"""Browser tests of the phone web app against a stubbed API: uv run --with pytest --with playwright pytest Tests/Web"""

from pathlib import Path

import pytest
from playwright.sync_api import Page, Route, sync_playwright

WEB = Path(__file__).parents[2] / 'Support' / 'Web'
BASE = 'http://maestro.test'
REF = {'kind': 'shell', 'index': 0}
PROJECT = {'id': 'p1', 'name': 'Proef', 'state': 'idle', 'panes': [{'ref': REF, 'state': 'idle'}]}
HOME = {'running': [PROJECT], 'active': [], 'inactive': [], 'waiting': [], 'commands': []}
PANE = {'ready': True, 'screen': '$ ls\nREADME.md\n$ ', 'pane': {'project': 'p1', 'pane': REF}, 'paneID': 'id1'}


def serve(route: Route) -> None:
    """Answers the API with the stubs above and every other path from Support/Web."""
    path = route.request.url.removeprefix(BASE).split('?')[0].split('#')[0]
    if path.startswith('/api/'):
        route.fulfill(json=HOME if path == '/api/home' else PANE)
    elif (file := WEB / (path.lstrip('/') or 'index.html')).is_file():
        route.fulfill(path=file)
    else:
        route.fulfill(status=404)


@pytest.fixture
def page():
    with sync_playwright() as p:
        browser = p.chromium.launch(channel='chrome')
        page = browser.new_page(viewport={'width': 390, 'height': 700}, is_mobile=True, has_touch=True)
        page.route(f'{BASE}/**', serve)
        # Counts the scrolls the app makes itself.
        page.add_init_script(
            'window.scrolls = 0; const to = window.scrollTo.bind(window);'
            'window.scrollTo = (...args) => { window.scrolls++; to(...args); };'
        )
        yield page
        browser.close()


def test_typing_a_shell_command_is_not_scrolled_away(page: Page):
    """iOS moves the page to show the field above the keyboard; a poll must not scroll it back."""
    page.goto(f'{BASE}/#/p/p1/shell/0')
    field = page.locator('.composer input')
    field.click()
    page.evaluate('window.scrolls = 0')
    page.wait_for_timeout(4500)  # two polls of the pane
    assert page.evaluate('window.scrolls') == 0


def test_a_poll_still_scrolls_to_the_bottom_when_not_typing(page: Page):
    """Without focus in the field the pane keeps following new output."""
    page.goto(f'{BASE}/#/p/p1/shell/0')
    page.locator('.composer input').wait_for()
    page.evaluate('window.scrolls = 0')
    page.wait_for_timeout(2500)
    assert page.evaluate('window.scrolls') >= 1
