#!/usr/bin/env python3
"""Phase 5 Selenium tests: the "small patch" demonstration.

The demo flow this proves end to end:
  1. Edit patches/banner.txt (one line of release text) and commit it.
  2. Run the Jenkins pipeline (Build Now, or the optional webhook).
  3. Stage 2 (apply_patches.sh) injects the text as
     <div id="release-banner">...</div> right after the <body> tag of
     both login pages, the images are rebuilt and redeployed, and
     Stage 10 runs this file against the live app.
  4. T1/T2 below read the SAME banner.txt from the checked-out commit
     and assert the deployed pages show exactly that text, so a
     changed banner.txt can only pass if the new text really went live.

Tests (each prints PASS/FAIL; the summary is printed at the end and
the process exits non-zero if any test fails):
  T1  Student portal login page shows the banner text from banner.txt.
  T2  Admin portal login page shows the banner text from banner.txt.
  T3  Seeded student logs in and reaches the dashboard.
  T4  Seeded admin logs in and reaches the dashboard.
  T5  The student events page lists a seeded event.

Run by Jenkins Stage 10 as:
    BASE_URL=http://localhost:8082 python3 tests/selenium/test_campus.py

Standalone (from the DevOps repo root, against a running deployment):
    BASE_URL=http://51.20.253.239:8082 python3 tests/selenium/test_campus.py

Headless Chrome flags, BASE_URL default, and driver handling:
  --headless=new --no-sandbox --disable-dev-shm-usage, BASE_URL env
  default http://localhost:8082. The driver is created with no
  executable path first, so Selenium Manager (built into Selenium
  4.6+) downloads the ChromeDriver matching the installed Google
  Chrome. If that fails and a chromedriver binary is available
  (CHROMEDRIVER_PATH env, or chromedriver on PATH), the driver is
  created again with that explicit binary as a fallback.

Seeded accounts (Phase 1 db/init.sql, lab only; overridable by env):
  student: student@campus.edu / Test@1234  -> Sara Ali
  admin:   admin@campus.edu   / Test@1234  -> System Admin
Seeded event asserted in T5: "AI in Education Seminar".
"""
import os
import shutil
import sys

from selenium import webdriver
from selenium.webdriver.chrome.options import Options
from selenium.webdriver.chrome.service import Service
from selenium.webdriver.common.by import By
from selenium.webdriver.support import expected_conditions as EC
from selenium.webdriver.support.ui import Select, WebDriverWait

BASE_URL = os.environ.get("BASE_URL", "http://localhost:8082").rstrip("/")
STUDENT_EMAIL = os.environ.get("STUDENT_EMAIL", "student@campus.edu")
STUDENT_PASSWORD = os.environ.get("STUDENT_PASSWORD", "Test@1234")
ADMIN_EMAIL = os.environ.get("ADMIN_EMAIL", "admin@campus.edu")
ADMIN_PASSWORD = os.environ.get("ADMIN_PASSWORD", "Test@1234")
SEEDED_EVENT = os.environ.get("SEEDED_EVENT", "AI in Education Seminar")

EXPECTED_BANNER = None  # set in main() from patches/banner.txt


def read_banner_text():
    """Read the release text the deployed pages must show.

    Looks in BANNER_FILE if set, then at patches/banner.txt relative
    to this file (tests/selenium/ -> repo root), then relative to the
    current working directory (the Jenkins workspace root).
    """
    candidates = []
    if os.environ.get("BANNER_FILE"):
        candidates.append(os.environ["BANNER_FILE"])
    here = os.path.dirname(os.path.abspath(__file__))
    candidates.append(os.path.join(here, "..", "..", "patches", "banner.txt"))
    candidates.append(os.path.join(os.getcwd(), "patches", "banner.txt"))
    for candidate in candidates:
        path = os.path.normpath(candidate)
        if os.path.isfile(path):
            with open(path, encoding="utf-8") as f:
                text = f.read().strip()
            if not text:
                raise AssertionError("Banner file is empty: " + path)
            return text
    raise AssertionError(
        "patches/banner.txt not found (looked in: "
        + ", ".join(os.path.normpath(c) for c in candidates)
        + ")"
    )


def create_driver():
    """Create a headless Chrome driver.

    Primary path: Selenium Manager (no driver path). Fallback: an
    explicit chromedriver binary from CHROMEDRIVER_PATH or PATH.
    """
    options = Options()
    options.add_argument("--headless=new")
    options.add_argument("--no-sandbox")
    options.add_argument("--disable-dev-shm-usage")
    options.add_argument("--disable-gpu")
    options.add_argument("--window-size=1280,800")
    try:
        driver = webdriver.Chrome(options=options)
    except Exception as first_error:  # noqa: BLE001 - fallback below
        chromedriver = os.environ.get("CHROMEDRIVER_PATH") or shutil.which(
            "chromedriver"
        )
        if not chromedriver:
            raise first_error
        print(
            "Selenium Manager driver setup failed ("
            + str(first_error)
            + "); falling back to chromedriver at "
            + chromedriver,
            flush=True,
        )
        driver = webdriver.Chrome(
            service=Service(executable_path=chromedriver), options=options
        )
    driver.set_page_load_timeout(30)
    return driver


def reset_session(driver):
    """Drop cookies so each test starts logged out."""
    driver.delete_all_cookies()


def banner_text_on_page(driver, url):
    """Return the visible text of #release-banner on the given page."""
    driver.get(url)
    wait = WebDriverWait(driver, 20)
    banner = wait.until(EC.presence_of_element_located((By.ID, "release-banner")))
    return banner.text.strip()


def login(driver, portal_path, user_type, email, password, expected_name):
    """Log in through a portal login page and assert the dashboard.

    portal_path is e.g. /app2_student_member. The login forms select
    the user type (student/member, or president/admin), then email and
    password. A successful login redirects to dashboard.php, which
    greets the user by name ("Welcome back, <name>!").
    """
    driver.get(BASE_URL + portal_path + "/login.php")
    wait = WebDriverWait(driver, 20)
    Select(driver.find_element(By.NAME, "user_type")).select_by_value(user_type)
    driver.find_element(By.NAME, "email").send_keys(email)
    driver.find_element(By.NAME, "password").send_keys(password)
    driver.find_element(By.CSS_SELECTOR, 'button[type="submit"]').click()
    wait.until(EC.url_contains("dashboard.php"))
    wait.until(
        lambda d: "Welcome back, " + expected_name in d.page_source,
        "dashboard welcome text not found after login",
    )


def test_t1_student_banner(driver):
    """T1: student portal login page shows the banner text."""
    if EXPECTED_BANNER is None:
        raise AssertionError("banner text could not be read; see startup output")
    actual = banner_text_on_page(
        driver, BASE_URL + "/app2_student_member/login.php"
    )
    assert actual == EXPECTED_BANNER, (
        "student login banner mismatch: expected "
        + repr(EXPECTED_BANNER)
        + ", got "
        + repr(actual)
    )


def test_t2_admin_banner(driver):
    """T2: admin portal login page shows the banner text."""
    if EXPECTED_BANNER is None:
        raise AssertionError("banner text could not be read; see startup output")
    actual = banner_text_on_page(
        driver, BASE_URL + "/app1_admin_president/login.php"
    )
    assert actual == EXPECTED_BANNER, (
        "admin login banner mismatch: expected "
        + repr(EXPECTED_BANNER)
        + ", got "
        + repr(actual)
    )


def test_t3_student_login(driver):
    """T3: seeded student logs in and reaches the dashboard."""
    login(
        driver,
        "/app2_student_member",
        "student",
        STUDENT_EMAIL,
        STUDENT_PASSWORD,
        "Sara Ali",
    )


def test_t4_admin_login(driver):
    """T4: seeded admin logs in and reaches the dashboard."""
    login(
        driver,
        "/app1_admin_president",
        "admin",
        ADMIN_EMAIL,
        ADMIN_PASSWORD,
        "System Admin",
    )


def test_t5_events_listed(driver):
    """T5: the student events page lists a seeded event."""
    login(
        driver,
        "/app2_student_member",
        "student",
        STUDENT_EMAIL,
        STUDENT_PASSWORD,
        "Sara Ali",
    )
    driver.get(BASE_URL + "/app2_student_member/student/events.php")
    wait = WebDriverWait(driver, 20)
    wait.until(
        lambda d: "Browse Events" in d.page_source,
        "events page heading not found",
    )
    assert SEEDED_EVENT in driver.page_source, (
        "seeded event not listed on the events page: "
        + repr(SEEDED_EVENT)
    )


TESTS = [
    ("T1", "student portal login page shows banner text", test_t1_student_banner),
    ("T2", "admin portal login page shows banner text", test_t2_admin_banner),
    ("T3", "seeded student logs in and reaches dashboard", test_t3_student_login),
    ("T4", "seeded admin logs in and reaches dashboard", test_t4_admin_login),
    ("T5", "events page lists a seeded event", test_t5_events_listed),
]


def main():
    global EXPECTED_BANNER
    print("BASE_URL: " + BASE_URL, flush=True)
    try:
        EXPECTED_BANNER = read_banner_text()
        print("Expected banner text: " + repr(EXPECTED_BANNER), flush=True)
    except AssertionError as exc:
        print("WARNING: " + str(exc), flush=True)
        EXPECTED_BANNER = None

    driver = create_driver()
    failures = []
    try:
        for test_id, description, test_fn in TESTS:
            try:
                reset_session(driver)
                test_fn(driver)
            except Exception as exc:  # noqa: BLE001 - report per test
                print(test_id + " " + description + ": FAIL - " + str(exc), flush=True)
                failures.append(test_id)
            else:
                print(test_id + " " + description + ": PASS", flush=True)
    finally:
        driver.quit()

    passed = len(TESTS) - len(failures)
    print(
        "SUMMARY: " + str(passed) + "/" + str(len(TESTS)) + " tests passed"
        + ("; failed: " + ", ".join(failures) if failures else ""),
        flush=True,
    )
    return 1 if failures else 0


if __name__ == "__main__":
    raise SystemExit(main())
