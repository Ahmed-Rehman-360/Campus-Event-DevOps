#!/usr/bin/env python3
"""Phase 4 Selenium smoke test (expanded in Phase 5).

Opens both login pages in headless Chrome and checks that each one
renders its login form (an email field and a password field). A PHP
fatal error, a DB outage surfacing as an error page, or a missing
frontend would mean the form is absent, so the test fails.

Run by Jenkins Stage 10 as:
    BASE_URL=http://localhost:8082 python3 tests/selenium/test_smoke.py

No pytest is needed: plain Python + the system-wide Selenium install
from the Phase 3 selenium role. Selenium Manager (built into
Selenium 4.6+) downloads the ChromeDriver matching the installed
Google Chrome on first use, so no driver path is set here.

Exit code: 0 when both pages pass, 1 otherwise.
"""
import os
import sys

from selenium import webdriver
from selenium.webdriver.chrome.options import Options
from selenium.webdriver.common.by import By
from selenium.webdriver.support import expected_conditions as EC
from selenium.webdriver.support.ui import WebDriverWait

BASE_URL = os.environ.get("BASE_URL", "http://localhost:8082").rstrip("/")
PAGES = [
    ("Admin/President login", "/app1_admin_president/login.php"),
    ("Student/Member login", "/app2_student_member/login.php"),
]


def check_page(driver, name, path):
    url = BASE_URL + path
    print(f"Opening {name}: {url}", flush=True)
    driver.get(url)
    wait = WebDriverWait(driver, 20)
    wait.until(EC.presence_of_element_located((By.NAME, "email")))
    wait.until(EC.presence_of_element_located((By.NAME, "password")))
    print(f"PASS: {name} renders its login form", flush=True)


def main():
    options = Options()
    options.add_argument("--headless=new")
    options.add_argument("--no-sandbox")
    options.add_argument("--disable-dev-shm-usage")
    options.add_argument("--disable-gpu")
    options.add_argument("--window-size=1280,800")
    driver = webdriver.Chrome(options=options)
    driver.set_page_load_timeout(30)
    try:
        for name, path in PAGES:
            check_page(driver, name, path)
    except Exception as exc:  # noqa: BLE001 - report any failure plainly
        print(f"FAIL: {exc}", file=sys.stderr, flush=True)
        return 1
    finally:
        driver.quit()
    print("Selenium smoke test: all pages passed", flush=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
