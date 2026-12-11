"""A question of a dialog with several questions shows where HP is above the question; a single question does not."""

import pytest
from conftest import BASE, CLAUDE_PANE
from playwright.sync_api import Page, expect

QUESTION = {'question': 'Van welk materiaal moet het tuinpad worden?', 'labels': ['Brick', 'Gravel'], 'fingerprint': 'f1'}


def open_pane(page: Page, monkeypatch: pytest.MonkeyPatch, choice: dict) -> Page:
    monkeypatch.setitem(CLAUDE_PANE, 'choice', choice)
    page.goto(f'{BASE}/#/p/p1/claude/0')
    expect(page.locator('.choice')).to_contain_text('1. Brick')
    return page


def test_a_step_shows_above_the_question(page: Page, monkeypatch: pytest.MonkeyPatch):
    pane = open_pane(page, monkeypatch, {**QUESTION, 'step': 'Vraag 2 van 3 · Pad'})
    step = pane.locator('.choice .step')
    expect(step).to_have_text('Vraag 2 van 3 · Pad')
    assert step.bounding_box()['y'] < pane.locator('.choice .question').bounding_box()['y']


def test_a_single_question_shows_no_step(page: Page, monkeypatch: pytest.MonkeyPatch):
    pane = open_pane(page, monkeypatch, QUESTION)
    expect(pane.locator('.choice .step')).to_have_count(0)


def test_a_choice_without_free_text_has_no_text_field(page: Page, monkeypatch: pytest.MonkeyPatch):
    pane = open_pane(page, monkeypatch, {**QUESTION, 'freeText': False})
    expect(pane.locator('.composer textarea')).to_have_count(0)


def test_a_choice_with_free_text_has_the_text_field(page: Page, monkeypatch: pytest.MonkeyPatch):
    pane = open_pane(page, monkeypatch, {**QUESTION, 'freeText': True})
    expect(pane.get_by_placeholder('Antwoord als tekst')).to_be_visible()
