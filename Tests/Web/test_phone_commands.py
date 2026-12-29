"""The command buttons under a Claude pane carry the colours and separators of the bar on the Mac and put their command in the text field."""

import pytest
from conftest import BASE, CLAUDE_PANE, CLAUDE_REF, HOME, until
from playwright.sync_api import Locator, Page, expect

COMMANDS = [
    {'title': 'clear', 'command': '/clear'},
    {'title': 'build', 'command': '/hp:build', 'color': '#3355AA', 'separated': False},
    {'title': 'handoff', 'command': '/hp:handoff', 'color': '#FFDD88', 'separated': True},
]


@pytest.fixture
def buttons(page: Page, monkeypatch: pytest.MonkeyPatch):
    monkeypatch.setitem(HOME, 'commands', COMMANDS)
    page.goto(f'{BASE}/#/p/p1/claude/0')
    buttons = page.locator('.commands button')
    expect(buttons).to_have_count(3)
    return buttons


def computed(locator, prop: str) -> str:
    return locator.evaluate(f'node => getComputedStyle(node).{prop}')


def test_a_button_without_colour_has_no_inline_style(buttons):
    assert buttons.nth(0).get_attribute('style') in (None, '')


def test_a_dark_colour_gets_white_text(buttons):
    assert computed(buttons.nth(1), 'backgroundColor') == 'rgb(51, 85, 170)'
    assert computed(buttons.nth(1), 'color') == 'rgb(255, 255, 255)'


def test_a_light_colour_gets_black_text(buttons):
    assert computed(buttons.nth(2), 'backgroundColor') == 'rgb(255, 221, 136)'
    assert computed(buttons.nth(2), 'color') == 'rgb(0, 0, 0)'


def test_one_separator_stands_right_before_the_separated_button(buttons, page: Page):
    expect(page.locator('.commands .sep')).to_have_count(1)
    expect(page.locator('.commands .sep + button')).to_have_text('handoff')


def sends(posts: list) -> list[dict]:
    return [body for path, body in posts if path == '/api/send']


def sent(page: Page, posts: list) -> tuple[str, bool]:
    """The text and submit of the one send the page made."""
    until(page, lambda: len(sends(posts)) == 1)
    return sends(posts)[0]['text'], sends(posts)[0]['submit']


def stuur(page: Page, pane: str, placeholder: str, text: str = '') -> None:
    """Opens the pane, fills its field and taps Stuur."""
    page.goto(f'{BASE}/#/p/p1/{pane}/0')
    page.get_by_placeholder(placeholder).fill(text)
    page.get_by_role('button', name='Stuur').click()


def test_a_tap_on_a_button_puts_the_command_in_the_field_and_sends_nothing(
    buttons: Locator, page: Page, posts: list
) -> None:
    buttons.nth(1).click()
    expect(page.get_by_placeholder('Bericht aan Claude')).to_have_value('/hp:build ')
    page.wait_for_timeout(300)
    assert sends(posts) == []


def test_a_tap_puts_the_command_before_the_text_already_in_the_field(buttons: Locator, page: Page) -> None:
    field = page.get_by_placeholder('Bericht aan Claude')
    field.fill('fix de knoppen')
    buttons.nth(1).click()
    expect(field).to_have_value('/hp:build fix de knoppen')


def test_stuur_after_a_tap_sends_the_command_with_enter(buttons: Locator, page: Page, posts: list) -> None:
    buttons.nth(1).click()
    page.get_by_role('button', name='Stuur').click()
    assert sent(page, posts) == ('/hp:build ', True)
    assert sends(posts)[0]['pane'] == {'project': 'p1', 'pane': CLAUDE_REF}


def test_stuur_with_an_empty_field_at_claude_sends_only_enter(page: Page, posts: list) -> None:
    stuur(page, 'claude', 'Bericht aan Claude')
    assert sent(page, posts) == ('', True)


def test_stuur_with_only_spaces_at_claude_sends_only_enter(page: Page, posts: list) -> None:
    stuur(page, 'claude', 'Bericht aan Claude', '   ')
    assert sent(page, posts) == ('', True)


def test_stuur_with_text_sends_the_text_with_enter(page: Page, posts: list) -> None:
    stuur(page, 'claude', 'Bericht aan Claude', 'doe maar')
    assert sent(page, posts) == ('doe maar', True)


def test_stuur_with_an_empty_field_at_an_open_choice_sends_nothing(
    page: Page, posts: list, monkeypatch: pytest.MonkeyPatch
) -> None:
    monkeypatch.setitem(CLAUDE_PANE, 'choice', {'question': 'Welke?', 'labels': ['Een', 'Twee'], 'fingerprint': 'f1'})
    stuur(page, 'claude', 'Antwoord als tekst')
    page.wait_for_timeout(300)
    assert sends(posts) == []


def test_stuur_with_an_empty_field_at_a_shell_sends_nothing(page: Page, posts: list) -> None:
    stuur(page, 'shell', 'Commando')
    page.wait_for_timeout(300)
    assert sends(posts) == []
