"""A question with check boxes: a button per option with its tick, and Volgende."""

import pytest
from conftest import BASE, CLAUDE_PANE
from playwright.sync_api import Page, expect

BOXES = {'question': 'Welke groenten?', 'labels': ['Carrot', 'Leek'], 'fingerprint': 'f1', 'checked': [True, False]}


@pytest.fixture
def pane(page: Page, monkeypatch: pytest.MonkeyPatch) -> Page:
    monkeypatch.setitem(CLAUDE_PANE, 'choice', BOXES)
    page.goto(f'{BASE}/#/p/p1/claude/0')
    expect(page.locator('.choice')).to_contain_text('Carrot')
    return page


def test_each_option_shows_its_tick(pane: Page) -> None:
    buttons = pane.locator('.choice button[aria-checked]')
    expect(buttons).to_have_count(2)
    expect(buttons.nth(0)).to_have_attribute('aria-checked', 'true')
    expect(buttons.nth(1)).to_have_attribute('aria-checked', 'false')
    expect(buttons.nth(0)).to_contain_text('☑')
    expect(buttons.nth(1)).to_contain_text('☐')


def test_a_tap_sends_the_index_without_next(pane: Page, posts: list) -> None:
    pane.locator('.choice button[aria-checked]').nth(1).click()
    expect(pane.locator('.choice button').first).to_be_enabled()
    assert ('/api/choose', {'pane': CLAUDE_PANE['pane'], 'paneID': 'id2', 'fingerprint': 'f1', 'index': 1}) in posts


def test_volgende_sends_next(pane: Page, posts: list) -> None:
    pane.get_by_role('button', name='Volgende').click()
    expect(pane.locator('.choice button').first).to_be_enabled()
    assert ('/api/choose', {'pane': CLAUDE_PANE['pane'], 'paneID': 'id2', 'fingerprint': 'f1', 'next': True}) in posts


def test_a_plain_choice_has_no_ticks_and_no_volgende(page: Page, monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setitem(CLAUDE_PANE, 'choice', {k: v for k, v in BOXES.items() if k != 'checked'})
    page.goto(f'{BASE}/#/p/p1/claude/0')
    expect(page.locator('.choice')).to_contain_text('1. Carrot')
    expect(page.locator('.choice button[aria-checked]')).to_have_count(0)
    expect(page.get_by_role('button', name='Volgende')).to_have_count(0)
