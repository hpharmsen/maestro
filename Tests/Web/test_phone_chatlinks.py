"""Paths in Claude's messages that the server lists in links open the file in the tab Bestanden (R184)."""

import pytest
from conftest import BASE, CLAUDE_PANE
from playwright.sync_api import Page, expect


def chat(page: Page, monkeypatch: pytest.MonkeyPatch, text: str, links: list[dict], sender: str = 'claude') -> None:
    monkeypatch.setitem(CLAUDE_PANE, 'chat', [{'sender': sender, 'text': text, 'time': '2026-12-08T10:00:00Z'}])
    monkeypatch.setitem(CLAUDE_PANE, 'links', links)
    page.goto(f'{BASE}/#/p/p1/claude/0')
    page.locator('.chat .msg').first.wait_for()


def test_a_code_span_in_links_opens_the_file(page: Page, monkeypatch):
    chat(page, monkeypatch, 'Plan staat in `docs/plan.md`.', [{'text': 'docs/plan.md', 'path': 'docs/plan.md'}])
    link = page.locator('.msg.claude a')
    expect(link).to_have_text('docs/plan.md')
    expect(link).to_have_attribute('href', '#/p/p1/files/docs/plan.md')
    expect(link).not_to_have_attribute('target', '_blank')
    link.click()
    expect(page).to_have_url(f'{BASE}/#/p/p1/files/docs/plan.md')
    expect(page.locator('.file .doc h4')).to_have_text('Plan')


def test_a_loose_word_in_links_becomes_a_link(page: Page, monkeypatch):
    chat(page, monkeypatch, 'Lees README.md eerst', [{'text': 'README.md', 'path': 'README.md'}])
    expect(page.locator('.msg.claude a[href="#/p/p1/files/README.md"]')).to_have_text('README.md')
    expect(page.locator('.msg.claude')).to_contain_text('Lees README.md eerst')


def test_a_loose_word_without_entry_stays_text(page: Page, monkeypatch):
    chat(page, monkeypatch, 'Lees README.md eerst', [])
    expect(page.locator('.msg.claude')).to_contain_text('Lees README.md eerst')
    expect(page.locator('.msg.claude a')).to_have_count(0)


def test_the_punctuation_after_a_word_stays_text(page: Page, monkeypatch):
    chat(page, monkeypatch, 'Zie README.md, en verder', [{'text': 'README.md', 'path': 'README.md'}])
    expect(page.locator('.msg.claude a')).to_have_text('README.md')
    expect(page.locator('.msg.claude p')).to_have_text('Zie README.md, en verder')


def test_a_line_number_links_to_the_file(page: Page, monkeypatch):
    chat(
        page,
        monkeypatch,
        'Fout in Sources/App.swift:42',
        [{'text': 'Sources/App.swift:42', 'path': 'Sources/App.swift'}],
    )
    link = page.locator('.msg.claude a')
    expect(link).to_have_text('Sources/App.swift:42')
    expect(link).to_have_attribute('href', '#/p/p1/files/Sources/App.swift')


def test_a_message_of_hp_gets_no_link(page: Page, monkeypatch):
    chat(page, monkeypatch, 'Lees README.md', [{'text': 'README.md', 'path': 'README.md'}], sender='hp')
    expect(page.locator('.msg.hp')).to_contain_text('Lees README.md')
    expect(page.locator('.msg.hp a')).to_have_count(0)


def test_http_links_keep_working(page: Page, monkeypatch):
    chat(
        page, monkeypatch, 'Zie [site](https://example.com) en README.md', [{'text': 'README.md', 'path': 'README.md'}]
    )
    expect(page.locator('.msg.claude a[href="https://example.com"]')).to_have_attribute('target', '_blank')
    expect(page.locator('.msg.claude a[href="#/p/p1/files/README.md"]')).to_have_count(1)
