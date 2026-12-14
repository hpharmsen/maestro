"""Editing a text file in the tab Bestanden: save, conflict, discard and leaving with changes."""

import pytest
from conftest import BASE, FILES, REPLIES
from playwright.sync_api import Page, expect

ROOT = f'{BASE}/#/p/p1/files'
SAVE = '/api/file/save'


def edit(page: Page, name: str = 'README.md') -> None:
    page.goto(f'{ROOT}/{name}')
    page.get_by_role('button', name='Bewerken').click()
    page.locator('textarea').wait_for()


def button(page: Page, name: str):
    return page.get_by_role('button', name=name, exact=True)


def saves(posts: list) -> list[dict]:
    return [body for path, body in posts if path == SAVE]


def test_edit_shows_the_raw_text_and_save_sends_it_and_shows_the_view(page: Page, posts, monkeypatch):
    monkeypatch.setitem(REPLIES, SAVE, {'json': {'version': 'v2'}})
    edit(page)
    expect(page.locator('textarea')).to_have_value('# Proef\n')
    page.locator('textarea').fill('# Nieuw\n')
    button(page, 'Opslaan').click()
    expect(page.locator('.file h3')).to_have_text('Nieuw')
    expect(page.locator('textarea')).to_have_count(0)
    assert saves(posts) == [
        {'project': 'p1', 'path': 'README.md', 'text': '# Nieuw\n', 'version': 'v1', 'force': False}
    ]
    button(page, 'Bewerken').click()
    expect(page.locator('textarea')).to_have_value('# Nieuw\n')
    button(page, 'Opslaan').click()
    expect(page.locator('textarea')).to_have_count(0)
    assert saves(posts)[-1]['version'] == 'v2'


def test_a_conflict_offers_overwrite_which_sends_the_same_text_with_force(page: Page, posts, monkeypatch):
    monkeypatch.setitem(REPLIES, SAVE, {'status': 409, 'json': {'error': 'Gewijzigd', 'changed': True}})
    edit(page)
    page.locator('textarea').fill('# Mijn versie\n')
    button(page, 'Opslaan').click()
    expect(button(page, 'Herladen')).to_be_visible()
    monkeypatch.setitem(REPLIES, SAVE, {'json': {'version': 'v3'}})
    button(page, 'Overschrijven').click()
    expect(page.locator('.file h3')).to_have_text('Mijn versie')
    assert [body['force'] for body in saves(posts)] == [False, True]
    assert {body['text'] for body in saves(posts)} == {'# Mijn versie\n'}


def test_a_conflict_offers_reload_which_shows_the_new_version(page: Page, posts, gets, monkeypatch):
    monkeypatch.setitem(REPLIES, SAVE, {'status': 409, 'json': {'error': 'Gewijzigd', 'changed': True}})
    edit(page)
    page.locator('textarea').fill('# Mijn versie\n')
    button(page, 'Opslaan').click()
    monkeypatch.setitem(
        FILES,
        'README.md',
        {
            'json': {
                'path': 'README.md',
                'kind': 'markdown',
                'text': '# Van Claude\n',
                'version': 'v2',
                'editable': True,
            }
        },
    )
    count = len([url for url in gets if url.startswith('/api/file?')])
    button(page, 'Herladen').click()
    expect(page.locator('.file h3')).to_have_text('Van Claude')
    expect(page.locator('textarea')).to_have_count(0)
    assert len([url for url in gets if url.startswith('/api/file?')]) > count
    assert len(saves(posts)) == 1


def test_another_error_keeps_the_text_and_shows_a_message(page: Page, monkeypatch):
    monkeypatch.setitem(REPLIES, SAVE, {'status': 500, 'json': {'error': 'Schijf vol'}})
    edit(page)
    page.locator('textarea').fill('# Bewaar mij\n')
    button(page, 'Opslaan').click()
    expect(page.locator('.status')).to_have_text('Schijf vol')
    expect(page.locator('textarea')).to_have_value('# Bewaar mij\n')
    expect(button(page, 'Opslaan')).to_be_enabled()


def test_cancel_without_a_change_goes_back_at_once(page: Page):
    edit(page)
    button(page, 'Annuleren').click()
    expect(page.locator('textarea')).to_have_count(0)
    expect(page.locator('.file h3')).to_have_text('Proef')


def test_cancel_with_a_change_asks_first_and_discard_goes_back(page: Page):
    edit(page)
    page.locator('textarea').fill('# Anders\n')
    button(page, 'Annuleren').click()
    expect(button(page, 'Doorgaan')).to_be_visible()
    expect(page.locator('textarea')).to_have_value('# Anders\n')
    button(page, 'Weggooien').click()
    expect(page.locator('textarea')).to_have_count(0)
    expect(page.locator('.file h3')).to_have_text('Proef')


def test_cancel_with_a_change_and_go_on_keeps_the_text(page: Page):
    edit(page)
    page.locator('textarea').fill('# Anders\n')
    button(page, 'Annuleren').click()
    button(page, 'Doorgaan').click()
    expect(page.locator('textarea')).to_have_value('# Anders\n')
    expect(button(page, 'Opslaan')).to_be_visible()


def test_another_tab_with_changes_asks_first_and_discard_opens_that_tab(page: Page):
    edit(page)
    page.locator('textarea').fill('# Anders\n')
    page.locator('.tabs .tab', has_text='Claude 1').click()
    expect(button(page, 'Weggooien')).to_be_visible()
    expect(page).to_have_url(f'{ROOT}/README.md')
    expect(page.locator('textarea')).to_have_value('# Anders\n')
    button(page, 'Weggooien').click()
    expect(page).to_have_url(f'{BASE}/#/p/p1/claude/0')
    expect(page.locator('.notice')).to_have_text('Nieuw gesprek')


def test_a_folder_in_the_same_tab_with_changes_asks_and_go_on_stays(page: Page):
    edit(page)
    page.locator('textarea').fill('# Anders\n')
    page.locator('.crumbs a', has_text='Proef').click()
    button(page, 'Doorgaan').click()
    expect(page).to_have_url(f'{ROOT}/README.md')
    expect(page.locator('textarea')).to_have_value('# Anders\n')


def test_closing_with_changes_is_held_by_beforeunload(page: Page):
    edit(page)
    held = 'dispatchEvent(new Event("beforeunload", {cancelable: true})) === false'
    assert not page.evaluate(held)
    page.locator('textarea').fill('# Anders\n')
    assert page.evaluate(held)


def test_the_field_stays_the_same_element_with_its_text_after_four_seconds(page: Page):
    edit(page)
    field = page.locator('textarea')
    field.fill('# Getypt\n')
    field.evaluate('node => node.dataset.kept = "yes"')
    page.evaluate('document.dispatchEvent(new Event("visibilitychange"))')
    page.wait_for_timeout(4000)
    expect(field).to_have_attribute('data-kept', 'yes')
    expect(field).to_have_value('# Getypt\n')


def test_a_double_tap_on_save_sends_one_request(page: Page, posts, monkeypatch):
    monkeypatch.setitem(REPLIES, SAVE, {'json': {'version': 'v2'}})
    edit(page)
    button(page, 'Opslaan').evaluate('node => { node.click(); node.click(); }')
    expect(page.locator('textarea')).to_have_count(0)
    assert len(saves(posts)) == 1


def test_a_file_with_mixed_line_ends_has_no_edit_button(page: Page, monkeypatch):
    monkeypatch.setitem(
        FILES,
        'README.md',
        {'json': {'path': 'README.md', 'kind': 'markdown', 'text': '# Proef\n', 'version': 'v1', 'editable': False}},
    )
    page.goto(f'{ROOT}/README.md')
    expect(page.locator('.file h3')).to_have_text('Proef')
    expect(page.get_by_text('Gemengde regeleindes, bewerk op de Mac')).to_be_visible()
    expect(button(page, 'Bewerken')).to_have_count(0)


@pytest.mark.parametrize('name', ['plan.pdf', 'logo.png'])
def test_a_file_that_is_no_text_has_no_edit_button(page: Page, name: str):
    page.goto(f'{ROOT}/{name}')
    page.locator('.file img').first.wait_for()
    expect(button(page, 'Bewerken')).to_have_count(0)


def test_the_text_with_its_closing_line_end_is_sent_unchanged(page: Page, posts, monkeypatch):
    monkeypatch.setitem(REPLIES, SAVE, {'json': {'version': 'v2'}})
    edit(page, 'notes.txt')
    button(page, 'Opslaan').click()
    expect(page.locator('textarea')).to_have_count(0)
    assert saves(posts)[0]['text'] == 'een\ntwee\n'


def test_the_field_does_not_correct_and_does_not_make_ios_zoom(page: Page):
    edit(page)
    field = page.locator('textarea')
    expect(field).to_have_attribute('spellcheck', 'false')
    expect(field).to_have_attribute('autocorrect', 'off')
    expect(field).to_have_attribute('autocapitalize', 'off')
    assert float(field.evaluate('node => getComputedStyle(node).fontSize').removesuffix('px')) >= 16


def test_go_on_is_the_primary_button_when_asked_to_discard(page: Page):
    edit(page)
    page.locator('textarea').fill('# Anders\n')
    button(page, 'Annuleren').click()
    expect(button(page, 'Doorgaan')).to_have_class('primary')
    expect(button(page, 'Weggooien')).not_to_have_class('primary')
