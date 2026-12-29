"""A dialog the phone cannot answer shows the chat and 'Beantwoord op de Mac', and takes no input."""

import pytest
from conftest import BASE, CLAUDE_PANE
from playwright.sync_api import Page, expect

CHAT = [{'sender': 'claude', 'text': 'Twee vragen voor je.'}]
ANSWER_ON_MAC = {'question': '', 'labels': [], 'fingerprint': ''}


@pytest.fixture
def pane(page: Page, monkeypatch: pytest.MonkeyPatch) -> Page:
    monkeypatch.setitem(CLAUDE_PANE, 'ready', False)
    monkeypatch.setitem(CLAUDE_PANE, 'chat', CHAT)
    monkeypatch.setitem(CLAUDE_PANE, 'choice', ANSWER_ON_MAC)
    page.goto(f'{BASE}/#/p/p1/claude/0')
    return page


def test_the_chat_stays_visible(pane: Page):
    expect(pane.locator('.chat')).to_contain_text('Twee vragen voor je.')
    expect(pane.get_by_text('Wacht op bevestiging op de Mac')).to_have_count(0)


def test_it_says_to_answer_on_the_mac(pane: Page):
    expect(pane.locator('.choice')).to_contain_text('Beantwoord op de Mac')


def test_it_takes_no_input(pane: Page):
    expect(pane.locator('.chat')).to_be_visible()
    expect(pane.locator('.composer textarea, .composer input')).to_have_count(0)
