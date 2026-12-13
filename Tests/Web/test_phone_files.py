"""The tab Bestanden: folders, breadcrumbs, the view of each kind of file and two columns on a wide screen."""

from urllib.parse import parse_qs, urlsplit

import pytest
from conftest import BASE, CLAUDE_PANE, DIRS, FILES, entry
from playwright.sync_api import Page, expect

ROOT = f'{BASE}/#/p/p1/files'


def markdown_file(monkeypatch: pytest.MonkeyPatch, name: str, text: str, kind: str = 'markdown') -> None:
    monkeypatch.setitem(
        FILES, name, {'json': {'path': name, 'kind': kind, 'text': text, 'version': 'v1', 'editable': True}}
    )


def open_file(page: Page, monkeypatch: pytest.MonkeyPatch, text: str, kind: str = 'markdown') -> None:
    name = 'proef.md' if kind == 'markdown' else 'proef.txt'
    markdown_file(monkeypatch, name, text, kind)
    page.goto(f'{ROOT}/{name}')
    page.locator('.file .doc, .file pre').first.wait_for()


def queries(gets: list[str], path: str) -> list[dict[str, str]]:
    return [
        {key: value[0] for key, value in parse_qs(urlsplit(url).query, keep_blank_values=True).items()}
        for url in gets
        if url.split('?')[0] == path
    ]


# Tab and navigation


def test_a_pane_has_a_files_tab_after_the_pane_tabs_that_opens_the_root(page: Page):
    page.goto(f'{BASE}/#/p/p1/shell/0')
    tabs = page.locator('.tabs .tab')
    expect(tabs).to_have_text(['Shell 1', 'Claude 1', 'Bestanden'])
    tabs.last.click()
    expect(page).to_have_url(ROOT)
    expect(page.locator('.tabs .tab.current')).to_have_text('Bestanden')
    expect(page.locator('.list .entry').first).to_have_text('docs')


def test_the_list_keeps_the_order_of_the_mac_and_a_folder_opens_with_breadcrumbs(page: Page):
    page.goto(ROOT)
    names = [item['name'] for item in DIRS['']['entries']]
    expect(page.locator('.list .entry')).to_have_text(names)
    expect(page.locator('.crumbs')).to_have_text('Proef')
    page.locator('.list .entry', has_text='docs').click()
    expect(page).to_have_url(f'{ROOT}/docs')
    expect(page.locator('.list .entry')).to_have_text(['plan.md', 'notes.md'])
    expect(page.locator('.crumbs')).to_have_text('Proef / docs')
    page.locator('.crumbs a', has_text='Proef').click()
    expect(page).to_have_url(ROOT)
    expect(page.locator('.list .entry').first).to_have_text('docs')


def test_a_tap_on_the_claude_tab_from_a_file_opens_the_chat(page: Page):
    page.goto(f'{ROOT}/README.md')
    page.locator('.file .doc').wait_for()
    page.locator('.tabs .tab', has_text='Claude 1').click()
    expect(page).to_have_url(f'{BASE}/#/p/p1/claude/0')
    expect(page.locator('.notice')).to_have_text('Nieuw gesprek')


def test_a_name_with_a_space_and_a_hash_goes_there_and_back_in_the_hash(page: Page, monkeypatch, gets):
    name = 'mijn plan #2.md'
    monkeypatch.setitem(DIRS, '', {'path': '', 'entries': [entry(name, 'markdown')]})
    markdown_file(monkeypatch, name, 'Hallo **daar**')
    page.goto(ROOT)
    page.locator('.list .entry', has_text=name).click()
    expect(page.locator('.file .doc strong')).to_have_text('daar')
    assert queries(gets, '/api/file')[-1]['path'] == name
    page.reload()
    expect(page.locator('.file .doc strong')).to_have_text('daar')
    expect(page.locator('.crumbs')).to_contain_text(name)


def test_a_reload_on_a_folder_shows_the_list_and_on_a_file_the_file(page: Page):
    page.goto(f'{ROOT}/docs')
    expect(page.locator('.list .entry')).to_have_text(['plan.md', 'notes.md'])
    page.reload()
    expect(page.locator('.list .entry')).to_have_text(['plan.md', 'notes.md'])
    page.goto(f'{ROOT}/docs/plan.md')
    page.reload()
    expect(page.locator('.file h4')).to_have_text('Plan')


def test_there_is_no_new_ask_for_the_file_after_four_seconds(page: Page, gets):
    page.goto(f'{ROOT}/README.md')
    page.locator('.file .doc').wait_for()
    page.wait_for_timeout(500)
    count = len(queries(gets, '/api/file')) + len(queries(gets, '/api/files'))
    page.wait_for_timeout(4000)
    assert len(queries(gets, '/api/file')) + len(queries(gets, '/api/files')) == count


# Markdown


def test_markdown_shows_a_heading_and_bold(page: Page, monkeypatch):
    open_file(page, monkeypatch, '## Kop\n\nDit is **vet**.')
    expect(page.locator('.file .doc h4')).to_have_text('Kop')
    expect(page.locator('.file .doc strong')).to_have_text('vet')


def test_frontmatter_is_one_block_at_the_top(page: Page, monkeypatch):
    open_file(page, monkeypatch, '---\ntitle: Plan\ndate: 2026-12-13\n---\n\n# Plan\n')
    first = page.locator('.file .doc > *').first
    expect(first).to_have_class('front')
    expect(first).to_have_text('title: Plan\ndate: 2026-12-13')
    expect(page.locator('.file .doc hr')).to_have_count(0)
    expect(page.locator('.file .doc p')).to_have_count(0)


def test_a_table_becomes_a_table_with_inline_formatting_in_the_cells(page: Page, monkeypatch):
    open_file(page, monkeypatch, '| Naam | Rol |\n|---|---|\n| **Anna** | test |\n| Bob | bouw |\n')
    expect(page.locator('.file table th')).to_have_text(['Naam', 'Rol'])
    expect(page.locator('.file table td')).to_have_count(4)
    expect(page.locator('.file table td strong')).to_have_text('Anna')


def test_a_wide_table_does_not_widen_the_page(page: Page, monkeypatch):
    head = '| ' + ' | '.join(f'Kolom nummer {i}' for i in range(10)) + ' |'
    row = '| ' + ' | '.join(f'waarde-{i}-lang' for i in range(10)) + ' |'
    open_file(page, monkeypatch, f'{head}\n|{"---|" * 10}\n{row}\n')
    page.locator('.file table').wait_for()
    assert page.evaluate('document.documentElement.scrollWidth') <= 390


def test_a_quote_a_fourth_level_heading_and_a_rule(page: Page, monkeypatch):
    open_file(page, monkeypatch, 'Begin\n\n> citaat\n\n#### Kop\n\n---\n\nEind')
    expect(page.locator('.file blockquote')).to_have_text('citaat')
    expect(page.locator('.file h6')).to_have_text('Kop')
    expect(page.locator('.file hr')).to_have_count(1)


def test_a_pipe_in_a_sentence_makes_no_table(page: Page, monkeypatch):
    open_file(page, monkeypatch, 'Kies a | b of c\nen verder')
    expect(page.locator('.file table')).to_have_count(0)
    expect(page.locator('.file .doc p')).to_contain_text('Kies a | b of c')


def test_html_in_a_table_cell_stays_literal(page: Page, monkeypatch):
    open_file(page, monkeypatch, '| A |\n|---|\n| <b>x</b> |\n')
    expect(page.locator('.file td')).to_have_text('<b>x</b>')
    expect(page.locator('b')).to_have_count(0)


def test_a_claude_message_with_a_table_shows_a_table(page: Page, monkeypatch):
    text = '| A | B |\n|---|---|\n| 1 | 2 |'
    monkeypatch.setitem(CLAUDE_PANE, 'chat', [{'sender': 'claude', 'text': text, 'time': '2026-12-08T10:00:00Z'}])
    page.goto(f'{BASE}/#/p/p1/claude/0')
    expect(page.locator('.msg.claude table td')).to_have_text(['1', '2'])


# Other kinds


def test_a_text_file_shows_a_pre_with_its_lines_and_literal_html(page: Page, monkeypatch):
    open_file(page, monkeypatch, 'een <b>x</b>\n  twee\ndrie', kind='text')
    pre = page.locator('.file pre')
    expect(pre).to_have_text('een <b>x</b>\n  twee\ndrie')
    expect(page.locator('b')).to_have_count(0)


def test_a_pdf_shows_a_lazy_image_per_page(page: Page, monkeypatch):
    monkeypatch.setitem(FILES, 'plan.pdf', {'json': {'path': 'plan.pdf', 'kind': 'pdf', 'pages': 12}})
    page.goto(f'{ROOT}/plan.pdf')
    images = page.locator('.file img')
    expect(images).to_have_count(12)
    sources = [images.nth(i).get_attribute('src') for i in range(12)]
    assert [parse_qs(urlsplit(src).query)['page'][0] for src in sources] == [str(i) for i in range(1, 13)]
    assert all(src.startswith('/api/pdf?') and 'path=plan.pdf' in src for src in sources)
    expect(images.first).to_have_attribute('loading', 'lazy')


def test_an_image_shows_an_img_to_the_image_route(page: Page):
    page.goto(f'{ROOT}/logo.png')
    image = page.locator('.file img')
    expect(image).to_have_attribute('src', '/api/image?project=p1&path=logo.png')


def test_an_other_file_is_grey_and_a_tap_does_nothing(page: Page):
    page.goto(ROOT)
    other = page.locator('.list .entry', has_text='app.bin')
    expect(other).to_have_class('entry other')
    expect(page.locator('.list a', has_text='app.bin')).to_have_count(0)
    other.click()
    expect(page).to_have_url(ROOT)


def test_a_large_file_says_it_is_too_large(page: Page):
    page.goto(ROOT)
    page.locator('.list .entry', has_text='big.log').click()
    expect(page.locator('.file')).to_have_text('Te groot om te tonen')


# States


def test_an_empty_folder_says_so(page: Page):
    page.goto(f'{ROOT}/Sources')
    expect(page.locator('.list')).to_have_text('Lege map')


def test_a_list_with_an_error_shows_that_error(page: Page, monkeypatch):
    monkeypatch.setitem(DIRS, '', {'path': '', 'entries': [], 'error': 'git faalde'})
    page.goto(ROOT)
    expect(page.locator('.list')).to_have_text('git faalde')


def test_a_file_that_is_gone_says_so_with_a_link_to_its_folder(page: Page):
    page.goto(f'{ROOT}/docs/weg.md')
    expect(page.locator('.file')).to_contain_text('Bestand bestaat niet meer')
    page.locator('.file a').click()
    expect(page).to_have_url(f'{ROOT}/docs')
    expect(page.locator('.list .entry')).to_have_text(['plan.md', 'notes.md'])


def test_a_network_error_shows_that_the_mac_is_not_reachable(page: Page):
    page.goto(ROOT)
    page.locator('.list .entry').first.wait_for()
    page.route(f'{BASE}/api/**', lambda route: route.abort())
    page.locator('.list .entry', has_text='docs').click()
    expect(page.locator('#offline')).to_be_visible()


# Two columns


def test_on_a_wide_screen_list_and_file_stand_side_by_side(page: Page):
    page.set_viewport_size({'width': 1180, 'height': 820})
    page.goto(f'{ROOT}/docs')
    expect(page.locator('.file')).to_have_text('Kies een bestand')
    page.locator('.list .entry', has_text='plan.md').click()
    expect(page.locator('.file h4')).to_have_text('Plan')
    list_box, file_box = page.locator('.list').bounding_box(), page.locator('.file').bounding_box()
    assert list_box['x'] + list_box['width'] <= file_box['x']
    expect(page.locator('.list .entry.current')).to_have_text('plan.md')
    page.locator('.list').evaluate('node => node.dataset.kept = "yes"')
    page.locator('.list .entry', has_text='notes.md').click()
    expect(page.locator('.file h4')).to_have_text('Notities')
    expect(page.locator('.list')).to_be_visible()
    expect(page.locator('.list')).to_have_attribute('data-kept', 'yes')
    expect(page.locator('.list .entry.current')).to_have_text('notes.md')


def test_on_a_narrow_screen_the_file_replaces_the_list(page: Page):
    page.goto(f'{ROOT}/docs')
    expect(page.locator('.file')).to_be_hidden()
    page.locator('.list .entry', has_text='plan.md').click()
    expect(page.locator('.file h4')).to_have_text('Plan')
    expect(page.locator('.list')).to_be_hidden()
