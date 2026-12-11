"""The settings panel of /usage shows its screen text instead of the chat, with one button that closes it."""

import pytest
from conftest import BASE, CLAUDE_PANE
from playwright.sync_api import Page, expect

SCREEN = 'Settings  Status   Config   Usage   Stats\n\nCurrent session\n████▌    93% used'
CLOSE = {'question': '', 'labels': ['Sluiten'], 'fingerprint': 'f-panel', 'freeText': False}


@pytest.fixture
def pane(page: Page, monkeypatch: pytest.MonkeyPatch) -> Page:
    monkeypatch.setitem(CLAUDE_PANE, 'ready', False)
    monkeypatch.delitem(CLAUDE_PANE, 'chat')
    monkeypatch.setitem(CLAUDE_PANE, 'screen', SCREEN)
    monkeypatch.setitem(CLAUDE_PANE, 'choice', CLOSE)
    page.goto(f'{BASE}/#/p/p1/claude/0')
    return page


def test_the_panel_shows_as_screen_text(pane: Page):
    expect(pane.locator('pre.screen')).to_contain_text('93% used')
    expect(pane.get_by_text('Wacht op bevestiging op de Mac')).to_have_count(0)


def test_it_takes_no_text(pane: Page):
    expect(pane.locator('pre.screen')).to_be_visible()
    expect(pane.locator('.composer textarea, .composer input')).to_have_count(0)


def test_closing_picks_the_one_option(pane: Page, posts: list):
    pane.locator('.choice button').click()
    expect(pane.locator('.choice button')).to_be_enabled()
    assert ('/api/choose', {'pane': CLAUDE_PANE['pane'], 'paneID': 'id2', 'fingerprint': 'f-panel', 'index': 0}) in posts
