"""The pane follows new output, but not while HP types."""

from playwright.sync_api import Page

from conftest import BASE


def test_typing_a_shell_command_is_not_scrolled_away(page: Page):
    """iOS moves the page to show the field above the keyboard; a poll must not scroll it back."""
    page.goto(f'{BASE}/#/p/p1/shell/0')
    field = page.locator('.composer input')
    field.click()
    page.evaluate('window.scrolls = 0')
    page.wait_for_timeout(4500)  # two polls of the pane
    assert page.evaluate('window.scrolls') == 0


def test_a_poll_still_scrolls_to_the_bottom_when_not_typing(page: Page):
    """Without focus in the field the pane keeps following new output."""
    page.goto(f'{BASE}/#/p/p1/shell/0')
    page.locator('.composer input').wait_for()
    page.evaluate('window.scrolls = 0')
    page.wait_for_timeout(2500)
    assert page.evaluate('window.scrolls') >= 1
