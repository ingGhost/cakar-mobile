"""Run an authenticated smoke on the normal local APK with a synthetic fixture."""
import json
import re
import shlex
import subprocess
import sys
import time
import xml.etree.ElementTree as xml
from pathlib import Path

serial, fixture_path, *options = sys.argv[1:]
dev_deletion = options == ['--dev-deletion']
package = 'id.cakar.app.dev' if dev_deletion else 'id.cakar.app.local'
fixture = json.loads(Path(fixture_path).read_text())
email = fixture['CAKAR_TEST_EMAIL']
if not re.fullmatch(r'emulator-\d+', serial) or not email.endswith('@example.invalid'):
    raise SystemExit('Use an isolated emulator and a synthetic account.')
if dev_deletion and not re.fullmatch(r'cakar-b09-[a-f0-9-]+@example\.invalid', email):
    raise SystemExit('Use the isolated HTTPS QA identity.')

def adb(*arguments, input_bytes=None):
    return subprocess.run(['adb', '-s', serial, *arguments], input=input_bytes,
                          stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, check=True, timeout=25).stdout

def nodes():
    adb('shell', 'uiautomator', 'dump', '/sdcard/cakar-qa.xml')
    return list(xml.fromstring(adb('exec-out', 'cat', '/sdcard/cakar-qa.xml')).iter('node'))

def labels(node):
    return [node.get('text', ''), *node.get('content-desc', '').splitlines()]

def wait(*expected):
    for _ in range(10):
        try:
            for node in reversed(nodes()):
                if any(expected_label in labels(node) for expected_label in expected):
                    return node
        except (subprocess.SubprocessError, xml.ParseError):
            pass
        time.sleep(.3)
    raise AssertionError('Missing screen state: ' + ' / '.join(expected))

def tap(node):
    x, y, right, bottom = map(int, re.findall(r'\d+', node.get('bounds')))
    adb('shell', 'input', 'tap', str((x + right) // 2), str((y + bottom) // 2))

def choose(*expected):
    tap(wait(*expected))

def back():
    adb('shell', 'input', 'keyevent', '4')

def login():
    adb('shell', 'am', 'start', '-W', '-n', package + '/id.cakar.app.MainActivity')
    wait('Sign in', 'Masuk')
    for index, value in enumerate((email, fixture['CAKAR_TEST_PASSWORD'])):
        fields = [n for n in nodes() if n.get('class') == 'android.widget.EditText']
        assert len(fields) == 2, 'Expected email and password fields'
        tap(fields[index])
        time.sleep(.7)
        adb('shell', input_bytes=('input text ' + shlex.quote(value) + '\nexit\n').encode())
        time.sleep(.3)
        back()
        time.sleep(.4)
    choose('Sign in', 'Masuk')
    finish_onboarding()

def finish_onboarding():
    ready = wait('Do this later', 'Lakukan nanti', 'Home', 'Beranda')
    if any(label in labels(ready) for label in ('Do this later', 'Lakukan nanti')):
        tap(ready)
        print('PASS APK completes first-session onboarding', flush=True)
    wait('Home', 'Beranda')

def more(*expected):
    choose('More', 'Lainnya')
    choose(*expected)

def scroll_find(*expected):
    for _ in range(14):
        for node in nodes():
            if any(value in label for value in expected for label in labels(node)):
                return node
        adb('shell', 'input', 'swipe', '540', '1650', '540', '680', '400')
    raise AssertionError('Missing item after scrolling: ' + ' / '.join(expected))

if options == ['--history-pages']:
    choose('Transactions', 'Transaksi')
    tap(scroll_find('Load more'))
    scroll_find('QA pagination anchor')
    print('PASS APK loads the next history page and reaches its anchor', flush=True)
    raise SystemExit()

if options == ['--quick-expense']:
    login()
    record = wait('Record', 'Catat')
    started = time.monotonic()
    tap(record)
    choose('Expense', 'Pengeluaran')
    wait('New transaction', 'Catat transaksi')
    fields = [n for n in nodes() if n.get('class') == 'android.widget.EditText']
    assert len(fields) == 1, 'Optional fields should start collapsed'
    tap(fields[0])
    adb('shell', 'input', 'text', '1234')
    back()
    choose('QA Expense')
    tap(scroll_find('Save', 'Simpan'))
    wait('Home', 'Beranda')
    elapsed = time.monotonic() - started
    choose('Transactions', 'Transaksi')
    scroll_find('1,234', '1.234')
    print(f'PASS APK saves a routine expense without optional fields. ADB/UIAutomator elapsed {elapsed:.2f} s.', flush=True)
    raise SystemExit()

if options == ['--appearance']:
    login()
    more('Settings', 'Pengaturan')
    choose('Theme', 'Tema')
    choose('Dark', 'Gelap')
    choose('Hide summary amounts', 'Sembunyikan nominal ringkasan')
    choose('Language', 'Bahasa')
    choose('Bahasa Indonesia')
    wait('Pengaturan')
    adb('shell', 'am', 'force-stop', package)
    adb('shell', 'am', 'start', '-W', '-n', package + '/id.cakar.app.MainActivity')
    wait('Beranda')
    choose('Tagihan')
    wait('QA Installment · 1/6')
    visible = [value for node in nodes() for value in labels(node)]
    assert any('Disembunyikan' in value for value in visible)
    assert not any('Rp 150.000' in value for value in visible)
    more('Pengaturan')
    wait('Gelap')
    print('PASS APK restores Indonesian, dark preference and hidden amounts after restart', flush=True)
    raise SystemExit()

if options == ['--announcement']:
    adb('shell', 'am', 'force-stop', package)
    adb('shell', 'am', 'start', '-W', '-n', package + '/id.cakar.app.MainActivity')
    choose('Announcements', 'Pengumuman')
    wait('Private notice for the test account.', 'Pesan privat untuk akun uji.')
    print('PASS APK displays a targeted announcement in the account language', flush=True)
    raise SystemExit()

if options in (['--deletion'], ['--dev-deletion']):
    login()
    if dev_deletion:
        adb('shell', 'am', 'force-stop', package)
        adb('shell', 'am', 'start', '-W', '-n', package + '/id.cakar.app.MainActivity')
        wait('Home', 'Beranda')
        print('PASS dev APK restores a Firebase session over HTTPS', flush=True)
    more('My profile', 'Profil saya')
    choose('Delete account', 'Hapus akun')
    choose('Cancel', 'Batal')
    wait(email)
    choose('Delete account', 'Hapus akun')
    password, = [n for n in nodes() if n.get('class') == 'android.widget.EditText']
    tap(password)
    adb('shell', input_bytes=('input text ' + shlex.quote(fixture['CAKAR_TEST_PASSWORD']) + '\nexit\n').encode())
    back()
    choose('Confirm deletion', 'Konfirmasi penghapusan')
    wait('Sign in', 'Masuk')
    assert not any(email in labels(node) for node in nodes())
    adb('shell', 'am', 'force-stop', package)
    adb('shell', 'am', 'start', '-W', '-n', package + '/id.cakar.app.MainActivity')
    wait('Sign in', 'Masuk')
    print('PASS APK cancels safely, reauthenticates, submits deletion and stays signed out after restart', flush=True)
    raise SystemExit()

login()
more('Wallets', 'Dompet')
wait('QA Source')
wait('QA Target')
choose('Open wallet details', 'Buka detail dompet')
wait('Recent ledger activity', 'Riwayat mutasi terakhir')
back()
print('PASS APK wallet list and ledger history', flush=True)

choose('Transactions', 'Transaksi')
wait('QA Household Bill', 'QA regular expense', 'QA Source', 'QA Target')
print('PASS APK transaction history with committed postings', flush=True)
more('Loans', 'Utang & piutang')
wait('QA Payable')
choose('Receivables', 'Piutang')
wait('QA Receivable')
back()
print('PASS APK payable and receivable lists', flush=True)

choose('Bills', 'Tagihan')
wait('QA Installment · 1/6')
wait('QA Household Bill')
print('PASS APK bill checklist and installment', flush=True)
more('Reports', 'Laporan')
if not any(
    {'Cash reconciliation', 'Rekonsiliasi kas'}.intersection(labels(node))
    for node in nodes()
):
    trend = wait('Monthly trend', 'Tren bulanan')
    left, top, right, bottom = map(int, re.findall(r'\d+', trend.get('bounds')))
    y = str((top + bottom) // 2)
    adb('shell', 'input', 'swipe', str((left + right) // 2), y, '100', y, '400')
choose('Cash reconciliation', 'Rekonsiliasi kas')
wait('Closing cash', 'Kas akhir periode')
choose('Monthly trend', 'Tren bulanan')
print('PASS APK report navigation and cash reconciliation', flush=True)
back()
more('Reminders', 'Pengingat')
wait('Reminders', 'Pengingat')
print('PASS APK reminder settings route', flush=True)
