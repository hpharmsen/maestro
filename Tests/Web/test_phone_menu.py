"""The project menu next to the title of a pane."""

import pytest
from playwright.sync_api import Page, expect

from conftest import BASE


def open_menu(page: Page) -> None:
    page.goto(f'{BASE}/#/p/p1/shell/0')
    page.locator('.top .menu-button').click()


def test_the_stop_button_under_the_pane_is_gone(page: Page):
    page.goto(f'{BASE}/#/p/p1/shell/0')
    page.locator('.composer input').wait_for()
    expect(page.locator('button.stop')).to_have_count(0)


def test_the_menu_has_the_four_project_actions(page: Page):
    open_menu(page)
    expect(page.locator('.menu button')).to_have_text(['Stoppen', 'Afsluiten', 'Naar inactief', 'Hernoemen'])


@pytest.mark.parametrize('label, path', [
    ('Stoppen', '/api/stop'), ('Afsluiten', '/api/close'), ('Naar inactief', '/api/deactivate')])
def test_a_confirmed_action_posts_and_goes_home(page: Page, posts, label, path):
    page.on('dialog', lambda dialog: dialog.accept())
    open_menu(page)
    page.locator('.menu button', has_text=label).click()
    expect(page).to_have_url(f'{BASE}/#/')
    assert (path, {'project': 'p1'}) in posts


def test_a_cancelled_action_posts_nothing(page: Page, posts):
    page.on('dialog', lambda dialog: dialog.dismiss())
    open_menu(page)
    page.locator('.menu button', has_text='Stoppen').click()
    page.wait_for_timeout(300)
    assert posts == []


def test_rename_posts_the_new_name(page: Page, posts):
    page.on('dialog', lambda dialog: dialog.accept('Nieuwe naam'))
    open_menu(page)
    page.locator('.menu button', has_text='Hernoemen').click()
    page.wait_for_timeout(300)
    assert ('/api/rename', {'project': 'p1', 'name': 'Nieuwe naam'}) in posts


def test_an_empty_name_posts_nothing(page: Page, posts):
    page.on('dialog', lambda dialog: dialog.accept('   '))
    open_menu(page)
    page.locator('.menu button', has_text='Hernoemen').click()
    page.wait_for_timeout(300)
    assert posts == []


def test_a_tap_on_the_title_goes_back_to_the_projects(page: Page):
    page.goto(f'{BASE}/#/p/p1/shell/0')
    page.locator('.top h1', has_text='Proef').click()
    expect(page).to_have_url(f'{BASE}/#/')
    expect(page.locator('.top h1')).to_have_text('Maestro')
