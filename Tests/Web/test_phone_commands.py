"""The command buttons under a Claude pane carry the colours and separators of the bar on the Mac."""

import pytest
from conftest import BASE, HOME
from playwright.sync_api import Page, expect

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
