"""The Janitor row on the home page carries the broom icon, and a project with an issue has the tab Issue."""

import re

import pytest
from conftest import BASE, CLAUDE_REF, HOME, PROJECT, REPLIES, until
from playwright.sync_api import Page, expect

ISSUE = {
    'id': '12',
    'severity': 'high',
    'place': 'Proef',
    'status': 'open',
    'updated': '1 u',
    'description': 'Import loopt vast',
}
SRC = '/api/janitor/issue?project=p1'
IDLE = re.compile(r'\bidle\b')
MUTED = re.compile(r'\bmuted\b')
TABS = ['Shell 1', 'Claude 1', 'Bestanden']
TABS_WITH_ISSUE = ['Shell 1', 'Claude 1', 'Issue', 'Bestanden']


@pytest.fixture
def with_issue(monkeypatch: pytest.MonkeyPatch) -> None:
    """The Mac shows the issue panel of issue 12 for the project."""
    monkeypatch.setitem(HOME, 'running', [{**PROJECT, 'issue': '12'}])
    monkeypatch.setitem(HOME, 'issues', [ISSUE])


def test_the_janitor_row_has_a_grey_icon_without_issues(page: Page) -> None:
    page.goto(BASE)
    icon = page.locator('.row.janitor img.icon')
    expect(icon).to_have_attribute('src', 'janitor.svg')
    expect(icon).to_have_class(IDLE)
    until(page, lambda: icon.evaluate('node => node.naturalWidth') > 0)
    box = icon.bounding_box()
    assert (box['width'], box['height']) == (36, 36)
    assert icon.evaluate('node => getComputedStyle(node).filter') == 'grayscale(1)'
    assert icon.evaluate('node => getComputedStyle(node).opacity') == '0.45'
    expect(page.locator('.row.janitor .name')).to_have_class(MUTED)


def test_the_janitor_row_has_a_coloured_icon_with_an_issue(page: Page, monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setitem(HOME, 'issues', [ISSUE])
    page.goto(BASE)
    icon = page.locator('.row.janitor img.icon')
    expect(icon).to_have_attribute('src', 'janitor.svg')
    expect(icon).not_to_have_class(IDLE)
    assert icon.evaluate('node => getComputedStyle(node).filter') == 'none'
    expect(page.locator('.row.janitor .name')).not_to_have_class(MUTED)


WAITING = {**ISSUE, 'id': '13', 'status': 'waiting-external', 'waiting': True}


def test_only_waiting_issues_leave_the_icon_grey_and_the_count_zero(
    page: Page, monkeypatch: pytest.MonkeyPatch
) -> None:
    monkeypatch.setitem(HOME, 'issues', [WAITING])
    page.goto(BASE)
    expect(page.locator('.row.janitor img.icon')).to_have_class(IDLE)
    expect(page.locator('.row.janitor .name')).to_have_class(MUTED)
    expect(page.locator('.row.janitor .count')).to_have_text('0')


def test_a_waiting_issue_stands_in_its_own_group_at_the_bottom(page: Page, monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setitem(HOME, 'issues', [ISSUE, WAITING])
    page.goto(f'{BASE}/#/janitor')
    expect(page.locator('.group-title strong')).to_have_text(['Fouten', 'Security', 'Wacht op extern'])
    expect(page.locator('.issue .number')).to_have_text(['#12', '#13'])
    expect(page.locator('.issue .status').nth(1)).not_to_have_class(re.compile(r'\bwaiting\b'))


def test_without_waiting_issues_there_is_no_waiting_group(page: Page, monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setitem(HOME, 'issues', [ISSUE])
    page.goto(f'{BASE}/#/janitor')
    expect(page.locator('.group-title strong')).to_have_text(['Fouten', 'Security'])


def test_a_project_without_issue_has_no_tab_issue(page: Page) -> None:
    page.goto(f'{BASE}/#/p/p1/claude/0')
    expect(page.locator('.tabs .tab')).to_have_text(TABS)


def test_a_project_with_issue_has_the_tab_issue_before_bestanden(page: Page, with_issue: None) -> None:
    page.goto(f'{BASE}/#/p/p1/claude/0')
    expect(page.locator('.tabs .tab')).to_have_text(TABS_WITH_ISSUE)
    page.locator('.tabs .tab', has_text='Issue').click()
    expect(page).to_have_url(f'{BASE}/#/p/p1/issue')
    expect(page.locator('.tabs .tab.current')).to_have_text('Issue')


def test_the_tab_issue_also_stands_in_the_tab_bestanden(page: Page, with_issue: None) -> None:
    page.goto(f'{BASE}/#/p/p1/files')
    expect(page.locator('.tabs .tab')).to_have_text(TABS_WITH_ISSUE)


def test_the_tab_issue_appears_when_the_mac_opens_an_issue(
    page: Page, with_issue: None, monkeypatch: pytest.MonkeyPatch
) -> None:
    monkeypatch.setitem(HOME, 'running', [PROJECT])
    page.goto(f'{BASE}/#/p/p1/claude/0')
    expect(page.locator('.tabs .tab')).to_have_text(TABS)
    monkeypatch.setitem(HOME, 'running', [{**PROJECT, 'issue': '12'}])
    expect(page.locator('.tabs .tab')).to_have_text(TABS_WITH_ISSUE)


def test_the_route_issue_shows_the_issue_in_a_frame(page: Page, with_issue: None) -> None:
    page.goto(f'{BASE}/#/p/p1/issue')
    expect(page.locator('iframe')).to_have_attribute('src', SRC)
    expect(page.frame_locator('iframe').locator('h1')).to_have_text('Issue 12')
    assert page.locator('iframe').bounding_box()['height'] > 300


def test_the_frame_is_not_built_again_at_the_next_ask(page: Page, gets: list[str], with_issue: None) -> None:
    page.goto(f'{BASE}/#/p/p1/issue')
    frame = page.locator('iframe')
    expect(frame).to_have_attribute('src', SRC)
    frame.evaluate('node => { node.kept = true; }')
    asked = gets.count('/api/home')
    until(page, lambda: gets.count('/api/home') > asked + 1, 10000)
    assert frame.evaluate('node => node.kept') is True
    assert gets.count(SRC) == 1


def test_a_tap_on_an_issue_ends_on_the_tab_issue(
    page: Page, posts: list, with_issue: None, monkeypatch: pytest.MonkeyPatch
) -> None:
    monkeypatch.setitem(REPLIES, '/api/janitor/open', {'json': {'project': 'p1', 'pane': CLAUDE_REF}})
    page.goto(f'{BASE}/#/janitor')
    page.locator('.issue .open').click()
    expect(page).to_have_url(f'{BASE}/#/p/p1/issue')
    expect(page.locator('iframe')).to_have_attribute('src', SRC)
    assert ('/api/janitor/open', {'issue': '12'}) in posts


def test_the_route_goes_to_the_project_when_the_issue_disappears(
    page: Page, with_issue: None, monkeypatch: pytest.MonkeyPatch
) -> None:
    page.goto(f'{BASE}/#/p/p1/issue')
    expect(page.locator('iframe')).to_have_attribute('src', SRC)
    monkeypatch.setitem(HOME, 'running', [PROJECT])
    # The project route opens on its first pane.
    expect(page).to_have_url(f'{BASE}/#/p/p1/shell/0', timeout=10000)
    expect(page.locator('iframe')).to_have_count(0)
    expect(page.locator('.tabs .tab')).to_have_text(TABS)
