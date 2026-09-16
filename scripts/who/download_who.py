from __future__ import annotations

from typing import cast
from pathlib import Path
from urllib.parse import urljoin, urlparse

import requests
from bs4 import BeautifulSoup

WHO_BASE_URL = "https://www.who.int"
BASE_DIR = Path(__file__).resolve().parent
DOWNLOAD_DIR = BASE_DIR / "downloads"
HEADERS = {
    "User-Agent": "GrowthMD WHO Standards Downloader",
}
REQUEST_TIMEOUT = 120


# ─────────────────────────────────────────────
# WHO pages
# ─────────────────────────────────────────────

SOURCES = {
    "weight-for-age": (
        "https://www.who.int/tools/child-growth-standards/"
        "standards/weight-for-age"
    ),
    "bmi-for-age": (
        "https://www.who.int/toolkits/child-growth-standards/"
        "standards/body-mass-index-for-age-bmi-for-age"
    ),
    "length-height-for-age": (
        "https://www.who.int/toolkits/child-growth-standards/"
        "standards/length-height-for-age"
    ),
    "weight-for-length-height": (
        "https://www.who.int/tools/child-growth-standards/"
        "standards/weight-for-length-height"
    ),
    "head-circumference-for-age": (
        "https://www.who.int/tools/child-growth-standards/"
        "standards/head-circumference-for-age"
    ),
    "arm-circumference-for-age": (
        "https://www.who.int/tools/child-growth-standards/"
        "standards/arm-circumference-for-age"
    ),
    "triceps-skinfold-for-age": (
        "https://www.who.int/tools/child-growth-standards/"
        "standards/triceps-skinfold-for-age"
    ),
    "subscapular-skinfold-for-age": (
        "https://www.who.int/tools/child-growth-standards/"
        "standards/subscapular-skinfold-for-age"
    ),
    "weight-velocity": (
        "https://www.who.int/tools/child-growth-standards/"
        "standards/weight-velocity"
    ),
    "length-velocity": (
        "https://www.who.int/tools/child-growth-standards/"
        "standards/length-velocity"
    ),
    "head-circumference-velocity": (
        "https://www.who.int/tools/child-growth-standards/"
        "standards/head-circumference-velocity"
    ),
}


# ─────────────────────────────────────────────
# Files we need
# ─────────────────────────────────────────────
#
# We explicitly define the files instead of downloading
# every "_z" file found on the WHO page.
#
# This prevents downloading:
#
#   - percentile tables
#   - expanded z-score tables
#   - duplicate links
#   - files that are not needed by the application
#
# ─────────────────────────────────────────────

FILES = {
    "weight-for-age": [
        "wfa_girls_0-to-5-years_zscores.xlsx",
        "wfa_boys_0-to-5-years_zscores.xlsx",
    ],

    "bmi-for-age": [
        "bmi_girls_0-to-2-years_zscores.xlsx",
        "bmi_girls_2-to-5-years_zscores.xlsx",
        "bmi_boys_0-to-2-years_zcores.xlsx",
        "bmi_boys_2-to-5-years_zscores.xlsx",
    ],

    "length-height-for-age": [
        "lhfa_girls_0-to-2-years_zscores.xlsx",
        "lhfa_girls_2-to-5-years_zscores.xlsx",
        "lhfa_boys_0-to-2-years_zscores.xlsx",
        "lhfa_boys_2-to-5-years_zscores.xlsx",
    ],

    "weight-for-length-height": [
        "wfl_girls_0-to-2-years_zscores.xlsx",
        "wfh_girls_2-to-5-years_zscores.xlsx",
        "wfl_boys_0-to-2-years_zscores.xlsx",
        "wfh_boys_2-to-5-years_zscores.xlsx",
    ],

    "head-circumference-for-age": [
        "hcfa-girls-0-5-zscores.xlsx",
        "hcfa-boys-0-5-zscores.xlsx",
    ],

    "arm-circumference-for-age": [
        "acfa-girls-3-5-zscores.xlsx",
        "acfa-boys-3-5-zscores.xlsx",
    ],

    "triceps-skinfold-for-age": [
        "tsfa-girls-3-5-zscores.xlsx",
        "tsfa-boys-3-5-zscores.xlsx",
    ],

    "subscapular-skinfold-for-age": [
        "ssfa-girls-3-5-zscores.xlsx",
        "ssfa-boys-3-5-zscores.xlsx",
    ],
}


def get_page(url: str) -> BeautifulSoup:
    """
    Download and parse a WHO page.
    """

    print(f"Fetching: {url}")

    response = requests.get(
        url,
        timeout=REQUEST_TIMEOUT,
        headers=HEADERS,
    )

    response.raise_for_status()

    return BeautifulSoup(response.text, "html.parser")


def extract_excel_links(page_url: str) -> dict[str, str]:
    """
    Extract all XLSX links from a WHO page.

    Returns:

        {
            "filename.xlsx": "https://...",
            ...
        }

    A dictionary automatically removes duplicate links.
    """

    soup = get_page(page_url)

    links: dict[str, str] = {}

    for anchor in soup.find_all("a", href=True):
        href = cast(str, anchor["href"])

        absolute_url = urljoin(
            WHO_BASE_URL,
            href,
        )

        if ".xlsx" not in absolute_url.lower():
            continue

        filename = Path(
            urlparse(absolute_url).path
        ).name

        if not filename:
            continue

        links[filename] = absolute_url

    return links


def download_file(
    url: str,
    destination: Path,
) -> None:
    """
    Download one file unless it already exists.
    """

    destination.parent.mkdir(
        parents=True,
        exist_ok=True,
    )

    if destination.exists():
        print(f"Already exists: {destination}")
        return

    print(f"Downloading: {url}")

    response = requests.get(
        url,
        timeout=REQUEST_TIMEOUT,
        headers=HEADERS,
    )

    response.raise_for_status()

    destination.write_bytes(
        response.content
    )

    print(f"Saved: {destination}")


def resolve_required_files(
    source_name: str,
    page_url: str,
) -> dict[str, str]:
    """
    Resolve the configured filenames against the
    current WHO page.

    This is intentionally strict.

    If WHO removes or renames one of the files,
    the script fails instead of silently downloading
    an incorrect file.
    """

    available_files = extract_excel_links(
        page_url
    )

    required_files = FILES[source_name]

    resolved: dict[str, str] = {}

    for filename in required_files:
        url = available_files.get(filename)

        if url is None:
            available = "\n".join(
                sorted(available_files.keys())
            )

            raise RuntimeError(
                f"\n"
                f"Required WHO file was not found.\n\n"
                f"Source: {source_name}\n"
                f"Expected: {filename}\n"
                f"Page: {page_url}\n\n"
                f"Available XLSX files:\n"
                f"{available}"
            )

        resolved[filename] = url

    return resolved


def main() -> None:
    print()
    print("=" * 60)
    print("WHO Child Growth Standards Downloader")
    print("=" * 60)

    for source_name, page_url in SOURCES.items():

        # Velocity files are intentionally skipped for now.
        #
        # They need a different conversion strategy because
        # WHO defines velocity standards for specific intervals.
        if source_name not in FILES:
            print()
            print(f"Skipping: {source_name}")
            print("Velocity standards will be handled separately.")
            continue

        print()
        print("=" * 60)
        print(source_name)
        print("=" * 60)

        files = resolve_required_files(
            source_name=source_name,
            page_url=page_url,
        )

        for filename, url in files.items():

            destination = (
                DOWNLOAD_DIR
                / source_name
                / filename
            )

            download_file(
                url=url,
                destination=destination,
            )

    print()
    print("=" * 60)
    print("Download completed successfully.")
    print("=" * 60)
    print()
    print(f"Files saved to: {DOWNLOAD_DIR}")


if __name__ == "__main__":
    main()
