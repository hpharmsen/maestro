"""Claude's messages in the chat get Markdown formatting; HP's stay plain text."""

import pytest
from conftest import BASE, CLAUDE_PANE
from playwright.sync_api import Page, expect


def chat(page: Page, monkeypatch: pytest.MonkeyPatch, *texts: str, sender: str = 'claude') -> None:
    monkeypatch.setitem(
        CLAUDE_PANE, 'chat', [{'sender': sender, 'text': text, 'time': '2026-12-08T10:00:00Z'} for text in texts]
    )
    page.goto(f'{BASE}/#/p/p1/claude/0')
    page.locator('.chat .msg').first.wait_for()


@pytest.mark.parametrize(
    'text, selector, inner',
    [
        ('Dit is **vet** hoor', '.msg.claude strong', 'vet'),
        ('Typ `code` hier', '.msg.claude code', 'code'),
        ('- punt', '.msg.claude ul li', 'punt'),
        ('1. stap', '.msg.claude ol li', 'stap'),
        ('## Kop', '.msg.claude h4', 'Kop'),
        ('```swift\nlet a = 1\nlet b = 2\n```', '.msg.claude pre', 'let a = 1\nlet b = 2'),
        ('Zie [site](https://example.com) maar', '.msg.claude a[href="https://example.com"]', 'site'),
    ],
)
def test_markdown_of_claude_becomes_elements(page: Page, monkeypatch, text, selector, inner):
    chat(page, monkeypatch, text)
    expect(page.locator(selector)).to_have_text(inner)


def test_a_link_opens_in_a_new_tab_without_opener(page: Page, monkeypatch):
    chat(page, monkeypatch, '[site](https://example.com)')
    link = page.locator('.msg.claude a')
    expect(link).to_have_attribute('target', '_blank')
    expect(link).to_have_attribute('rel', 'noopener')


def test_a_javascript_link_stays_text(page: Page, monkeypatch):
    chat(page, monkeypatch, 'Klik [x](javascript:1) niet')
    expect(page.locator('.msg.claude')).to_contain_text('[x](javascript:1)')
    expect(page.locator('.msg.claude a')).to_have_count(0)


def test_html_in_the_text_stays_literal(page: Page, monkeypatch):
    chat(page, monkeypatch, 'Een <b>x</b> tag')
    expect(page.locator('.msg.claude')).to_contain_text('<b>x</b>')
    expect(page.locator('b')).to_have_count(0)


def test_a_message_of_hp_stays_plain(page: Page, monkeypatch):
    chat(page, monkeypatch, 'Dit is **vet**', sender='hp')
    expect(page.locator('.msg.hp')).to_contain_text('**vet**')
    expect(page.locator('.msg.hp strong')).to_have_count(0)
