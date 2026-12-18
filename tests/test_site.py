"""Checks for the course site. They read the HTML files; no server is needed.

pytest runs every function whose name starts with test_.
A check passes if no assert inside it fails.
"""

from html.parser import HTMLParser  # Python's built-in HTML reader
from pathlib import Path  # a tidy way to work with file paths

SITE = Path(__file__).parent.parent / "site"   # the site/ folder, next to tests/
PAGES = sorted(SITE.glob("*.html"))             # every .html file in site/


class LinkFinder(HTMLParser):
    """Reads one page and collects its <title> and every href= and src= in it."""

    def __init__(self):
        super().__init__()
        self.links = []           # every link and image address found
        self.title = ""           # the text inside <title>...</title>
        self._in_title = False    # are we inside <title> right now?

    def handle_starttag(self, tag, attrs):
        """Called for every opening tag, for example <a href="modules.html">."""
        self._in_title = tag == "title"
        for name, value in attrs:
            if name in ("href", "src"):
                self.links.append(value)

    def handle_data(self, data):
        """Called for the text between tags."""
        if self._in_title:
            self.title += data


def read(page):
    """Read one page and return its LinkFinder (with .title and .links)."""
    finder = LinkFinder()
    finder.feed(page.read_text())
    return finder


def test_there_are_pages():
    """The site has at least its three pages."""
    assert len(PAGES) >= 3


def test_every_page_has_a_title_and_a_version():
    """Every page has a browser-tab title, and the version placeholder in its footer."""
    for page in PAGES:
        assert read(page).title.strip(), f"{page.name} has no <title>"
        assert "__VERSION__" in page.read_text(), f"{page.name} does not show the version"


def test_no_broken_links():
    """Every link inside the site points to a file that exists."""
    for page in PAGES:
        for link in read(page).links:
            if link.startswith(("http://", "https://", "#", "mailto:")):
                continue                                   # outside links are not checked
            target = SITE / link.lstrip("/").split("#")[0]  # "/css/x.css" -> site/css/x.css
            assert target.exists(), f"{page.name} links to {link}, which does not exist"


def test_home_links_to_modules():
    """Visitors can reach the modules page from the home page."""
    assert "modules.html" in read(SITE / "index.html").links


def test_all_ten_modules_are_listed():
    """Nobody deleted a module from the list by mistake."""
    modules = (SITE / "modules.html").read_text()
    for number in range(101, 111):                         # 101, 102, ... 110
        assert f"CDOPS {number}" in modules

def test_home_links_to_faq():
    """Visitors can reach the questions and answers page from the home page."""
    assert "faq.html" in read(SITE / "index.html").links
