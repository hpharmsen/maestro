"""The + before the field of a Claude pane sends a file to the Mac."""

from urllib.parse import parse_qs, urlsplit

import pytest
from conftest import BASE, CLAUDE_PANE, REPLIES
from playwright.sync_api import Page, expect

FOTO = {'name': 'foto.png', 'mimeType': 'image/png', 'buffer': b'PNGDATA'}


def test_a_claude_pane_has_a_file_input_in_the_attach_label(page: Page):
    page.goto(f'{BASE}/#/p/p1/claude/0')
    expect(page.locator('.composer .attach input[type=file]')).to_have_count(1)


def test_a_shell_pane_has_no_attach(page: Page):
    page.goto(f'{BASE}/#/p/p1/shell/0')
    page.locator('.composer input[type=text]').wait_for()
    expect(page.locator('.composer .attach')).to_have_count(0)


def test_a_chosen_file_is_posted_to_upload_with_the_pane_in_the_query(page: Page, posts):
    page.goto(f'{BASE}/#/p/p1/claude/0')
    page.locator('.composer .attach input[type=file]').set_input_files(FOTO)
    expect(page.locator('.status')).to_have_text('Staat klaar bij Claude')
    expect(page.locator('.status')).not_to_have_class('error')
    path, body = next(post for post in posts if post[0].startswith('/api/upload?'))
    query = {key: value[0] for key, value in parse_qs(urlsplit(path).query).items()}
    assert query == {
        'project': 'p1',
        'column': 'claude',
        'slot': '0',
        'paneID': CLAUDE_PANE['paneID'],
        'name': 'foto.png',
    }
    assert body == b'PNGDATA'


def test_a_413_shows_the_error_of_the_mac(page: Page, monkeypatch: pytest.MonkeyPatch):
    monkeypatch.setitem(REPLIES, '/api/upload', {'status': 413, 'json': {'error': 'Te groot'}})
    page.goto(f'{BASE}/#/p/p1/claude/0')
    page.locator('.composer .attach input[type=file]').set_input_files(FOTO)
    expect(page.locator('.status')).to_have_text('Te groot')
    expect(page.locator('.status')).to_have_class('status error')
