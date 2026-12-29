"""A pane that takes no input line shows its screen text with keys; a choice has a link to it and back."""

import pytest
from conftest import BASE, CLAUDE_KEYS_PANE, CLAUDE_PANE, REPLIES, until
from playwright.sync_api import Page, expect

QUESTION = {'question': 'Welke kleur?', 'labels': ['Rood', 'Blauw'], 'fingerprint': 'f1'}
KEYS = [
    ('↑', 'up'),
    ('↓', 'down'),
    ('←', 'left'),
    ('→', 'right'),
    ('Spatie', 'space'),
    ('Enter', 'enter'),
    ('Esc', 'esc'),
    ('Tab', 'tab'),
]
DIGITS = [(str(digit), str(digit)) for digit in range(1, 10)]


@pytest.fixture
def keys_pane(page: Page, monkeypatch: pytest.MonkeyPatch) -> Page:
    """The pane as the server answers it for a trust dialog: keys, screen text, no chat and no choice."""
    monkeypatch.setitem(CLAUDE_PANE, 'ready', False)
    monkeypatch.setitem(CLAUDE_PANE, 'keys', True)
    monkeypatch.setitem(CLAUDE_PANE, 'screen', CLAUDE_KEYS_PANE['screen'])
    monkeypatch.delitem(CLAUDE_PANE, 'chat')
    page.goto(f'{BASE}/#/p/p1/claude/0')
    expect(page.locator('pre.screen')).to_be_visible()
    return page


def test_it_shows_the_screen_and_the_keys(keys_pane: Page) -> None:
    expect(keys_pane.locator('pre.screen')).to_contain_text('Yes, I trust this folder')
    expect(keys_pane.locator('.keys button')).to_have_count(len(KEYS) + len(DIGITS))


def test_it_takes_no_text_and_no_commands(keys_pane: Page) -> None:
    expect(keys_pane.locator('.composer textarea, .composer input')).to_have_count(0)
    expect(keys_pane.locator('.commands button')).to_have_count(0)
    expect(keys_pane.get_by_text('op de Mac')).to_have_count(0)


@pytest.mark.parametrize(('label', 'key'), [*KEYS, *DIGITS])
def test_a_tap_sends_the_key_by_name(keys_pane: Page, posts: list, label: str, key: str) -> None:
    keys_pane.locator('.keys button').get_by_text(label, exact=True).click()
    until(keys_pane, lambda: ('/api/keys', {'pane': CLAUDE_PANE['pane'], 'paneID': 'id2', 'key': key}) in posts)


def test_a_conflict_says_so(keys_pane: Page, monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setitem(REPLIES, '/api/keys', {'status': 409, 'json': {'error': 'x'}})
    keys_pane.locator('.keys button').get_by_text('Enter', exact=True).click()
    expect(keys_pane.locator('.status')).to_have_text('Veranderd op de Mac, niet verstuurd')


def test_a_choice_has_the_link_to_the_screen_and_back(page: Page, monkeypatch: pytest.MonkeyPatch, gets: list) -> None:
    monkeypatch.setitem(CLAUDE_PANE, 'choice', QUESTION)
    page.goto(f'{BASE}/#/p/p1/claude/0')
    page.get_by_text('Scherm en toetsen').click()
    expect(page.locator('pre.screen')).to_contain_text('Do you trust')
    assert any('column=claude' in url and 'keys=1' in url for url in gets)
    gets.clear()
    page.get_by_text('Terug').click()
    expect(page.locator('.choice button').first).to_be_visible()
    assert gets and 'keys=1' not in gets[-1]


def test_a_plain_input_line_has_no_link(page: Page) -> None:
    page.goto(f'{BASE}/#/p/p1/claude/0')
    expect(page.locator('.composer textarea')).to_be_visible()
    expect(page.get_by_text('Scherm en toetsen')).to_have_count(0)
