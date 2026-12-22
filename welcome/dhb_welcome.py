#!/usr/bin/env python3
"""DHB Welcome — first-login bundle picker (Phase C GUI).

Replaces the kdialog checklist with a graphite card window matching the
approved mock: falcon header, bundle cards with honest approximate
download sizes, live-updating total, Skip / Install selected, EN/AR
with full RTL mirroring.

Bundle definitions come from bundles.json next to this file
(/usr/share/dhb-welcome/bundles.json when installed) — single source
of truth, no package list is hardcoded here. Package names from that
file are validated against a strict pattern before any of them reach
the privileged (pkexec) shell, and they are passed as argv, never
interpolated into a shell string.

Install path (unchanged from the kdialog version): apt via pkexec
(adds i386 first when Gaming is selected), then user Flatpaks from
Flathub (Telegram). Marker/log paths are unchanged:
~/.config/dhb-welcome-done, ~/.cache/dhb-welcome.log. Skipping writes
the marker and Welcome never nags again; it stays re-openable from
the app launcher (dhb-welcome --force, handled by the launcher).
"""

import json
import os
import re
import sys

from PyQt6.QtCore import QProcess, Qt
from PyQt6.QtGui import QFont, QIcon, QPixmap
from PyQt6.QtWidgets import (
    QApplication, QFrame, QGridLayout, QHBoxLayout, QLabel, QMainWindow,
    QMessageBox, QPlainTextEdit, QProgressBar, QPushButton, QScrollArea,
    QStackedWidget, QVBoxLayout, QWidget,
)

APP_DIR = os.path.dirname(os.path.abspath(__file__))
MARKER = os.path.expanduser("~/.config/dhb-welcome-done")
LOG = os.path.expanduser("~/.cache/dhb-welcome.log")

# Debian package name (+ optional :i386-style arch qualifier). Anything
# else in bundles.json is refused before it can reach pkexec.
PKG_RE = re.compile(r"^[a-z0-9][a-z0-9+.\-]*(:[a-z0-9]+)?$")
FLATPAK_RE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9_.\-]*$")
# Bundle ids and icon names become file paths / dict keys: keep them
# to a safe alphabet so a malformed bundles.json cannot traverse.
ID_RE = re.compile(r"^[a-z0-9][a-z0-9\-]*$")

STRINGS = {
    "en": {
        "window": "Welcome",
        "title": "Welcome to DHB-OS",
        "subtitle": ("Your system starts light — only the essentials are "
                     "installed. Add what you actually use; everything "
                     "else stays off your disk."),
        "origin": ("Packages are downloaded from the Debian repositories. "
                   "Telegram comes from Flathub."),
        "discover_name": "More in Discover",
        "discover_desc": ("Thousands of apps, installable any time. "
                          "Nothing here is required."),
        "discover_open": "Open Discover →",
        "size": "≈ {mb} MB download",
        "selected_none": "Nothing selected — your system stays as light as it is.",
        "selected": "Selected: {n} {bundles} · ≈ {mb} MB download{notes}",
        "bundle_one": "bundle",
        "bundle_many": "bundles",
        "skip": "Skip for now",
        "install": "Install selected",
        "confirm_title": "Install these bundles?",
        "confirm_body": ("Approximate download: {mb} MB{notes}.\n\n"
                         "Packages are downloaded from the Debian "
                         "repositories.{flatpak}\n"
                         "You will be asked for your password."),
        "confirm_flatpak": " Telegram comes from Flathub.",
        "cancel": "Cancel",
        "install_now": "Install now",
        "installing_title": "Installing your bundles…",
        "stage_apt": "Downloading and installing packages…",
        "stage_flatpak": "Installing Telegram from Flathub…",
        "stage_wait": "Waiting for your password…",
        "show_log": "Show details",
        "hide_log": "Hide details",
        "done_title": "Done — your bundles are installed.",
        "done_body": ("Everything else is available in Discover "
                      "whenever you need it."),
        "failed_title": "Installation did not finish.",
        "failed_body": ("Check your internet connection, then try again. "
                        "Nothing was marked as done, so Welcome will "
                        "offer these bundles again.\n\nFull log: {log}"),
        "retry": "Try again",
        "close": "Close",
        "back": "Back",
        "skip_q_title": "Skip for now?",
        "skip_q_body": ("You can run DHB Welcome again anytime from "
                        "the app launcher."),
        "installing_close": ("Installation is running. Please wait for "
                             "it to finish."),
    },
    "ar": {
        "window": "مرحباً",
        "title": "مرحباً بك في DHB-OS",
        "subtitle": ("يبدأ نظامك خفيفاً — الأساسيات فقط مثبّتة. أضف ما "
                     "تستخدمه فعلاً؛ وكل ما عداه يبقى خارج قرصك."),
        "origin": "تُنزَّل الحزم من مستودعات Debian. ويأتي Telegram من Flathub.",
        "discover_name": "المزيد في Discover",
        "discover_desc": ("آلاف التطبيقات، قابلة للتثبيت في أي وقت. "
                          "لا شيء هنا إلزامي."),
        "discover_open": "← افتح Discover",
        "size": "≈ {mb} ميغابايت تنزيل",
        "selected_none": "لم يُحدَّد شيء — يبقى نظامك خفيفاً كما هو.",
        "selected": "المحدد: {bundles} · ≈ {mb} ميغابايت تنزيل{notes}",
        "bundle_one": "حزمة واحدة",
        "bundle_two": "حزمتان",
        "bundle_few": "{n} حزم",
        "bundle_many": "{n} حزمة",
        "skip": "تخطَّ الآن",
        "install": "ثبّت المحدد",
        "confirm_title": "تثبيت هذه الحزم؟",
        "confirm_body": ("التنزيل التقريبي: {mb} ميغابايت{notes}.\n\n"
                         "تُنزَّل الحزم من مستودعات Debian.{flatpak}\n"
                         "سيُطلب منك إدخال كلمة المرور."),
        "confirm_flatpak": " ويأتي Telegram من Flathub.",
        "cancel": "إلغاء",
        "install_now": "ثبّت الآن",
        "installing_title": "جارٍ تثبيت حزمك…",
        "stage_apt": "جارٍ تنزيل الحزم وتثبيتها…",
        "stage_flatpak": "جارٍ تثبيت Telegram من Flathub…",
        "stage_wait": "بانتظار كلمة المرور…",
        "show_log": "إظهار التفاصيل",
        "hide_log": "إخفاء التفاصيل",
        "done_title": "تم — ثُبّتت حزمك.",
        "done_body": "كل ما عداها متاح في Discover متى احتجته.",
        "failed_title": "لم يكتمل التثبيت.",
        "failed_body": ("تحقق من اتصالك بالإنترنت ثم حاول مجدداً. لم يُعلَّم "
                        "شيء كمُنجز، لذا سيعرض Welcome هذه الحزم من جديد."
                        "\n\nالسجل الكامل: {log}"),
        "retry": "حاول مجدداً",
        "close": "إغلاق",
        "back": "رجوع",
        "skip_q_title": "التخطي الآن؟",
        "skip_q_body": "يمكنك تشغيل DHB Welcome مجدداً في أي وقت من مشغّل التطبيقات.",
        "installing_close": "التثبيت جارٍ. انتظر حتى ينتهي من فضلك.",
    },
}

STYLE = """
QMainWindow, QWidget#page { background: #17181B; }
QLabel { color: #F4F4F5; background: transparent; }
QLabel#subtitle, QLabel#muted { color: #9A9DA2; }
QLabel#origin { color: #8A8D91; font-size: 12px; }
QFrame#card {
    background: #1E1F23; border: 1px solid rgba(199,201,204,0.13);
    border-radius: 12px;
}
QFrame#card:hover { border-color: rgba(199,201,204,0.35); }
QFrame#card[selected="true"] {
    background: #222127; border: 1px solid rgba(166,25,46,0.85);
}
QLabel#cardName { font-size: 17px; font-weight: 600; }
QLabel#cardDesc { color: #9A9DA2; font-size: 13px; }
QLabel#cardSize { color: #8A8D91; font-size: 12px; }
QLabel#check {
    border: 2px solid #3A3B41; border-radius: 7px; color: #FFFFFF;
    font-size: 14px; font-weight: 700;
}
QLabel#check[on="true"] { background: #A6192E; border-color: #A6192E; }
QPushButton {
    background: #26272C; color: #C7C9CC; border: 1px solid rgba(199,201,204,0.13);
    border-radius: 8px; padding: 11px 26px; font-size: 14px; font-weight: 500;
}
QPushButton:hover { background: #2D2E34; }
QPushButton:disabled { color: #5C5E63; background: #1E1F23; }
QPushButton#primary {
    background: #A6192E; color: #FFFFFF; border-color: transparent;
    font-weight: 600;
}
QPushButton#primary:hover { background: #B81E35; }
QPushButton#primary:disabled { background: #4A222B; color: #9A9DA2; }
QPushButton#lang {
    padding: 5px 12px; font-size: 12px; border-radius: 6px;
}
QPushButton#lang[active="true"] { background: #A6192E; color: #FFFFFF; }
QPushButton#link {
    background: transparent; border: none; color: #C7C9CC;
    padding: 0; text-align: left; font-size: 13px;
}
QPushButton#link:hover { color: #FFFFFF; }
QProgressBar {
    background: #26272C; border: none; border-radius: 4px; height: 8px;
}
QProgressBar::chunk { background: #A6192E; border-radius: 4px; }
QPlainTextEdit {
    background: #111214; color: #C7C9CC; border: 1px solid rgba(199,201,204,0.13);
    border-radius: 8px; font-family: monospace; font-size: 11px;
}
QScrollArea { border: none; background: transparent; }
QScrollBar:vertical { background: transparent; width: 10px; }
QScrollBar::handle:vertical { background: #3A3B41; border-radius: 5px; }
QScrollBar::add-line:vertical, QScrollBar::sub-line:vertical { height: 0; }
"""


def validate_bundles(data):
    """Structural validation of bundles.json before any of it reaches
    the UI or pkexec. Raises ValueError with a plain reason; the
    caller shows it instead of crashing with a traceback. Nothing is
    pre-selected here or anywhere else: bundles are opt-in."""
    if not isinstance(data, dict) or not isinstance(
            data.get("bundles"), list) or not data["bundles"]:
        raise ValueError("bundles.json: no bundles list")
    seen = set()
    for bundle in data["bundles"]:
        if not isinstance(bundle, dict):
            raise ValueError("bundles.json: bundle is not an object")
        bid = bundle.get("id", "")
        if not isinstance(bid, str) or not ID_RE.match(bid):
            raise ValueError(f"bundles.json: bad bundle id {bid!r}")
        if bid in seen:
            raise ValueError(f"bundles.json: duplicate bundle id {bid!r}")
        seen.add(bid)
        if not isinstance(bundle.get("name"), str) or not bundle["name"]:
            raise ValueError(f"bundles.json: bundle {bid} has no name")
        icon = bundle.get("icon", bid)
        if not isinstance(icon, str) or not ID_RE.match(icon):
            raise ValueError(f"bundles.json: bad icon name {icon!r}")
        size = bundle.get("size_mb_estimate", 0)
        if isinstance(size, bool) or not isinstance(size, int) or size < 0:
            raise ValueError(f"bundles.json: bad size for {bid}")
        if bundle.get("add_architecture") not in (None, "i386"):
            raise ValueError(f"bundles.json: bad architecture for {bid}")
        for key, pattern in (("apt", PKG_RE), ("flatpak", FLATPAK_RE)):
            names = bundle.get(key, [])
            if not isinstance(names, list) or not all(
                    isinstance(n, str) and pattern.match(n) for n in names):
                raise ValueError(f"bundles.json: bad {key} list for {bid}")
        if not bundle.get("apt") and not bundle.get("flatpak"):
            raise ValueError(f"bundles.json: bundle {bid} installs nothing")
        # Optional safety copy (usbguard): warning is shown before
        # install, post_install after. Plain strings only.
        for key in ("warning", "warning_ar",
                    "post_install", "post_install_ar"):
            if key in bundle and not isinstance(bundle[key], str):
                raise ValueError(f"bundles.json: bad {key} for {bid}")
    return data["bundles"]


def load_bundles():
    """bundles.json: next to this file, else the repo welcome/ dir."""
    for path in (os.path.join(APP_DIR, "bundles.json"),
                 "/usr/share/dhb-welcome/bundles.json",
                 os.path.join(APP_DIR, "..", "welcome", "bundles.json")):
        if os.path.isfile(path):
            with open(path, encoding="utf-8") as fh:
                return validate_bundles(json.load(fh))
    raise FileNotFoundError("bundles.json not found")


def falcon_pixmap(size=92):
    for path in ("/usr/share/icons/hicolor/256x256/apps/dhb-falcon.png",
                 "/usr/share/pixmaps/dhb-falcon.png",
                 os.path.join(APP_DIR, "..", "branding",
                              "falcon-mark-transparent.png")):
        if os.path.isfile(path):
            pix = QPixmap(path)
            if not pix.isNull():
                return pix.scaled(size, size,
                                  Qt.AspectRatioMode.KeepAspectRatio,
                                  Qt.TransformationMode.SmoothTransformation)
    icon = QIcon.fromTheme("dhb-falcon")
    return icon.pixmap(size, size) if not icon.isNull() else QPixmap()


def bundle_icon(name, size=34):
    for base in (os.path.join(APP_DIR, "icons"),
                 "/usr/share/dhb-welcome/icons"):
        path = os.path.join(base, name + ".svg")
        if os.path.isfile(path):
            icon = QIcon(path)
            if not icon.isNull():
                return icon.pixmap(size, size)
    return QPixmap()


def plan_install(bundles, selected_ids):
    """Pure install plan: (apt packages, flatpaks, need_i386, total_mb,
    size notes). Raises ValueError on any name that fails validation —
    nothing unvalidated ever reaches pkexec."""
    packages, flatpaks, notes = [], [], []
    need_i386 = False
    total_mb = 0
    for bundle in bundles:
        if bundle["id"] not in selected_ids:
            continue
        for pkg in bundle.get("apt", []):
            if not PKG_RE.match(pkg):
                raise ValueError(f"refusing suspicious package name: {pkg!r}")
            if pkg not in packages:
                packages.append(pkg)
        for app in bundle.get("flatpak", []):
            if not FLATPAK_RE.match(app):
                raise ValueError(f"refusing suspicious flatpak id: {app!r}")
            if app not in flatpaks:
                flatpaks.append(app)
        if bundle.get("add_architecture") == "i386":
            need_i386 = True
        total_mb += int(bundle.get("size_mb_estimate", 0))
        if bundle.get("size_note"):
            notes.append(bundle)
    return packages, flatpaks, need_i386, total_mb, notes


def bundle_notes(bundles, selected_ids, lang, key):
    """Warning / post-install copy for selected bundles, in the UI
    language with English fallback. Empty string when none."""
    localized = key + "_ar" if lang == "ar" else key
    parts = []
    for bundle in bundles:
        if bundle["id"] in selected_ids:
            text = bundle.get(localized) or bundle.get(key)
            if text:
                parts.append(text)
    return "\n\n".join(parts)


def mark_done():
    # Best effort: a marker failure must never crash Skip/Close;
    # worst case Welcome simply offers the bundles again next login.
    try:
        os.makedirs(os.path.dirname(MARKER), exist_ok=True)
        open(MARKER, "a").close()
    except OSError:
        pass


class BundleCard(QFrame):
    def __init__(self, bundle, lang, on_toggle):
        super().__init__()
        self.bundle = bundle
        self.selected = False
        self.on_toggle = on_toggle
        self.setObjectName("card")
        self.setProperty("selected", "false")
        self.setCursor(Qt.CursorShape.PointingHandCursor)
        self.setFocusPolicy(Qt.FocusPolicy.StrongFocus)
        self.setMinimumHeight(168)

        s = STRINGS[lang]
        layout = QVBoxLayout(self)
        layout.setContentsMargins(20, 18, 20, 16)
        layout.setSpacing(6)

        head = QHBoxLayout()
        icon = QLabel()
        icon.setPixmap(bundle_icon(bundle.get("icon", bundle["id"])))
        head.addWidget(icon)
        head.addStretch()
        self.check = QLabel("")
        self.check.setObjectName("check")
        self.check.setProperty("on", "false")
        self.check.setFixedSize(26, 26)
        self.check.setAlignment(Qt.AlignmentFlag.AlignCenter)
        head.addWidget(self.check)
        layout.addLayout(head)

        name = QLabel(bundle.get("name_ar" if lang == "ar" else "name",
                                 bundle["name"]))
        name.setObjectName("cardName")
        layout.addWidget(name)

        desc = QLabel(bundle.get("tagline_ar" if lang == "ar" else "tagline",
                                 bundle.get("description", "")))
        desc.setObjectName("cardDesc")
        desc.setWordWrap(True)
        layout.addWidget(desc)

        layout.addStretch()
        note = bundle.get("size_note_ar" if lang == "ar" else "size_note", "")
        size_text = s["size"].format(mb=bundle.get("size_mb_estimate", 0))
        if note:
            size_text += " " + note
        size = QLabel(size_text)
        size.setObjectName("cardSize")
        layout.addWidget(size)

    def mousePressEvent(self, event):
        self.set_selected(not self.selected)
        self.on_toggle()
        super().mousePressEvent(event)

    def keyPressEvent(self, event):
        if event.key() in (Qt.Key.Key_Space, Qt.Key.Key_Return,
                           Qt.Key.Key_Enter):
            self.set_selected(not self.selected)
            self.on_toggle()
            event.accept()
            return
        super().keyPressEvent(event)

    def set_selected(self, value):
        self.selected = value
        self.setProperty("selected", "true" if value else "false")
        self.check.setProperty("on", "true" if value else "false")
        self.check.setText("✓" if value else "")
        for widget in (self, self.check):
            widget.style().unpolish(widget)
            widget.style().polish(widget)


class WelcomeWindow(QMainWindow):
    def __init__(self, bundles, lang):
        super().__init__()
        self.bundles = bundles
        self.lang = lang
        self.cards = []
        self.process = None
        self.installing = False
        self.finished_ok = False
        self.plan = None
        self.stage = None
        self.log_fh = None

        self.setMinimumSize(980, 660)
        self.resize(1180, 780)
        self.stack = QStackedWidget()
        self.setCentralWidget(self.stack)
        self.build_pick_page()
        self.apply_language(lang)

    # -- language ------------------------------------------------------
    def tr(self, key):
        return STRINGS[self.lang][key]

    def apply_language(self, lang):
        self.lang = lang
        rtl = lang == "ar"
        QApplication.instance().setLayoutDirection(
            Qt.LayoutDirection.RightToLeft if rtl
            else Qt.LayoutDirection.LeftToRight)
        self.setWindowTitle(self.tr("window"))
        selected = {c.bundle["id"] for c in self.cards if c.selected}
        self.build_pick_page()
        for card in self.cards:
            if card.bundle["id"] in selected:
                card.set_selected(True)
        self.update_total()
        self.stack.setCurrentIndex(0)

    # -- pick page -----------------------------------------------------
    def build_pick_page(self):
        page = QWidget()
        page.setObjectName("page")
        outer = QVBoxLayout(page)
        outer.setContentsMargins(48, 36, 48, 32)
        outer.setSpacing(0)

        # Language toggle (EN/AR first-class; mock has none — kept small).
        lang_row = QHBoxLayout()
        lang_row.addStretch()
        for code, label in (("en", "EN"), ("ar", "العربية")):
            btn = QPushButton(label)
            btn.setObjectName("lang")
            btn.setProperty("active", "true" if code == self.lang else "false")
            btn.clicked.connect(lambda _=False, c=code: self.apply_language(c))
            lang_row.addWidget(btn)
        outer.addLayout(lang_row)
        outer.addSpacing(10)

        head = QHBoxLayout()
        head.setSpacing(26)
        falcon = QLabel()
        falcon.setPixmap(falcon_pixmap())
        head.addWidget(falcon)
        titles = QVBoxLayout()
        title = QLabel(self.tr("title"))
        title.setFont(QFont("Noto Sans", 30, QFont.Weight.DemiBold))
        titles.addWidget(title)
        subtitle = QLabel(self.tr("subtitle"))
        subtitle.setObjectName("subtitle")
        subtitle.setWordWrap(True)
        subtitle.setFont(QFont("Noto Sans", 13))
        titles.addWidget(subtitle)
        origin = QLabel(self.tr("origin"))
        origin.setObjectName("origin")
        titles.addWidget(origin)
        head.addLayout(titles, 1)
        outer.addLayout(head)
        outer.addSpacing(30)

        grid_host = QWidget()
        grid = QGridLayout(grid_host)
        grid.setSpacing(14)
        grid.setContentsMargins(0, 0, 0, 0)
        self.cards = []
        for i, bundle in enumerate(self.bundles):
            card = BundleCard(bundle, self.lang, self.update_total)
            self.cards.append(card)
            grid.addWidget(card, i // 4, i % 4)
        grid.addWidget(self.discover_card(),
                       len(self.bundles) // 4, len(self.bundles) % 4)
        for col in range(4):
            grid.setColumnStretch(col, 1)

        scroll = QScrollArea()
        scroll.viewport().setStyleSheet("background: #17181B;")
        grid_host.setStyleSheet("background: #17181B;")
        scroll.setWidgetResizable(True)
        scroll.setWidget(grid_host)
        scroll.setHorizontalScrollBarPolicy(
            Qt.ScrollBarPolicy.ScrollBarAlwaysOff)
        outer.addWidget(scroll, 1)
        outer.addSpacing(24)

        foot = QHBoxLayout()
        self.total_label = QLabel()
        self.total_label.setFont(QFont("Noto Sans", 12))
        foot.addWidget(self.total_label)
        foot.addStretch()
        skip = QPushButton(self.tr("skip"))
        skip.clicked.connect(self.skip)
        foot.addWidget(skip)
        self.install_btn = QPushButton(self.tr("install"))
        self.install_btn.setObjectName("primary")
        self.install_btn.clicked.connect(self.show_confirm)
        foot.addWidget(self.install_btn)
        outer.addLayout(foot)

        if self.stack.count():
            old = self.stack.widget(0)
            self.stack.removeWidget(old)
            old.deleteLater()
        self.stack.insertWidget(0, page)

    def discover_card(self):
        card = QFrame()
        card.setObjectName("card")
        card.setMinimumHeight(168)
        layout = QVBoxLayout(card)
        layout.setContentsMargins(20, 18, 20, 16)
        layout.setSpacing(6)
        icon = QLabel()
        icon.setPixmap(bundle_icon("discover"))
        layout.addWidget(icon)
        name = QLabel(self.tr("discover_name"))
        name.setObjectName("cardName")
        layout.addWidget(name)
        desc = QLabel(self.tr("discover_desc"))
        desc.setObjectName("cardDesc")
        desc.setWordWrap(True)
        layout.addWidget(desc)
        layout.addStretch()
        open_btn = QPushButton(self.tr("discover_open"))
        open_btn.setObjectName("link")
        open_btn.setCursor(Qt.CursorShape.PointingHandCursor)
        open_btn.clicked.connect(
            lambda: QProcess.startDetached("plasma-discover", []))
        layout.addWidget(open_btn, alignment=Qt.AlignmentFlag.AlignLeft)
        return card

    def selected_ids(self):
        return {c.bundle["id"] for c in self.cards if c.selected}

    def notes_text(self, note_bundles):
        key = "size_note_ar" if self.lang == "ar" else "size_note"
        parts = [b[key] for b in note_bundles if b.get(key)]
        return (" " + " ".join(parts)) if parts else ""

    def update_total(self):
        ids = self.selected_ids()
        _, _, _, total_mb, notes = plan_install(self.bundles, ids)
        if not ids:
            self.total_label.setText(self.tr("selected_none"))
        elif self.lang == "ar":
            n = len(ids)
            if n == 1:
                bundles_word = self.tr("bundle_one")
            elif n == 2:
                bundles_word = self.tr("bundle_two")
            elif n <= 10:
                bundles_word = self.tr("bundle_few").format(n=n)
            else:
                bundles_word = self.tr("bundle_many").format(n=n)
            self.total_label.setText(self.tr("selected").format(
                bundles=bundles_word, mb=total_mb,
                notes=self.notes_text(notes)))
        else:
            self.total_label.setText(self.tr("selected").format(
                n=len(ids),
                bundles=self.tr("bundle_one" if len(ids) == 1
                                else "bundle_many"),
                mb=total_mb, notes=self.notes_text(notes)))
        self.install_btn.setEnabled(bool(ids))

    # -- confirm / install pages --------------------------------------
    def simple_page(self, title_text, body_text, buttons):
        page = QWidget()
        page.setObjectName("page")
        layout = QVBoxLayout(page)
        layout.setContentsMargins(48, 44, 48, 36)
        falcon = QLabel()
        falcon.setPixmap(falcon_pixmap(72))
        layout.addWidget(falcon)
        layout.addSpacing(18)
        title = QLabel(title_text)
        title.setFont(QFont("Noto Sans", 24, QFont.Weight.DemiBold))
        title.setWordWrap(True)
        layout.addWidget(title)
        layout.addSpacing(10)
        body = QLabel(body_text)
        body.setObjectName("muted")
        body.setWordWrap(True)
        body.setFont(QFont("Noto Sans", 13))
        layout.addWidget(body)
        layout.addStretch()
        row = QHBoxLayout()
        row.addStretch()
        for label, primary, handler in buttons:
            btn = QPushButton(label)
            if primary:
                btn.setObjectName("primary")
            btn.clicked.connect(handler)
            row.addWidget(btn)
        layout.addLayout(row)
        return page

    def show_page(self, page):
        while self.stack.count() > 1:
            old = self.stack.widget(1)
            self.stack.removeWidget(old)
            old.deleteLater()
        self.stack.addWidget(page)
        self.stack.setCurrentIndex(1)

    def show_confirm(self):
        ids = self.selected_ids()
        self.selected_bundle_ids = ids
        self.plan = plan_install(self.bundles, ids)
        _, flatpaks, _, total_mb, notes = self.plan
        names = []
        for bundle in self.bundles:
            if bundle["id"] in ids:
                names.append(bundle.get(
                    "name_ar" if self.lang == "ar" else "name",
                    bundle["name"]))
        body = " · ".join(names) + "\n\n" + self.tr("confirm_body").format(
            mb=total_mb, notes=self.notes_text(notes),
            flatpak=self.tr("confirm_flatpak") if flatpaks else "")
        warnings = bundle_notes(self.bundles, ids, self.lang, "warning")
        if warnings:
            body += "\n\n" + warnings
        self.show_page(self.simple_page(
            self.tr("confirm_title"), body,
            [(self.tr("cancel"), False,
              lambda: self.stack.setCurrentIndex(0)),
             (self.tr("install_now"), True, self.start_install)]))

    def start_install(self):
        packages, flatpaks, need_i386, _, _ = self.plan
        self.installing = True
        try:
            os.makedirs(os.path.dirname(LOG), exist_ok=True)
            self.log_fh = open(LOG, "w", encoding="utf-8")
        except OSError:
            self.log_fh = open(os.devnull, "w", encoding="utf-8")

        page = QWidget()
        page.setObjectName("page")
        layout = QVBoxLayout(page)
        layout.setContentsMargins(48, 44, 48, 36)
        title = QLabel(self.tr("installing_title"))
        title.setFont(QFont("Noto Sans", 24, QFont.Weight.DemiBold))
        layout.addWidget(title)
        layout.addSpacing(14)
        self.stage_label = QLabel(self.tr("stage_wait"))
        self.stage_label.setObjectName("muted")
        layout.addWidget(self.stage_label)
        layout.addSpacing(12)
        progress = QProgressBar()
        progress.setRange(0, 0)  # indeterminate: apt gives no honest %
        progress.setTextVisible(False)
        layout.addWidget(progress)
        layout.addSpacing(18)
        self.log_view = QPlainTextEdit()
        self.log_view.setReadOnly(True)
        self.log_view.setMaximumBlockCount(400)
        self.log_view.hide()
        layout.addWidget(self.log_view, 1)
        toggle = QPushButton(self.tr("show_log"))
        toggle.setObjectName("link")
        toggle.setCursor(Qt.CursorShape.PointingHandCursor)

        def flip():
            visible = not self.log_view.isVisible()
            self.log_view.setVisible(visible)
            toggle.setText(self.tr("hide_log" if visible else "show_log"))

        toggle.clicked.connect(flip)
        layout.addWidget(toggle, alignment=Qt.AlignmentFlag.AlignLeft)
        self.show_page(page)

        if packages:
            self.stage = "apt"
            self.run_process(
                "pkexec",
                ["/bin/bash", "-c",
                 'set -e\n'
                 'if [ "$1" = "1" ]; then dpkg --add-architecture i386; fi\n'
                 'usbguard_flag="$2"\n'
                 'shift 2\n'
                 # A broken extra repo (or no network yet) must not
                 # block the install attempt itself; apt install
                 # still fails honestly if lists/packages are absent.
                 # Lock timeout: first-boot unattended-upgrades may
                 # hold the dpkg lock for a while.
                 'apt-get -o DPkg::Lock::Timeout=180 update || '
                 'echo "warning: apt-get update failed, trying install"\n'
                 # Recommends off, like the core image: bundle sizes
                 # in bundles.json are computed that way, and the
                 # functional recommends are named in the bundle.
                 'DEBIAN_FRONTEND=noninteractive apt-get '
                 '-o DPkg::Lock::Timeout=180 '
                 'install -y --no-install-recommends "$@"\n'
                 # USBGuard is opt-in twice over: selecting the
                 # bundle installs it, but the service is left
                 # disabled until the user generates a policy and
                 # enables it — enabling blindly can block the
                 # keyboard/mouse. Never remove this guard.
                 'if [ "$usbguard_flag" = "1" ]; then\n'
                 '  systemctl disable --now usbguard.service || true\n'
                 # Verify, do not just claim: if the unit is still
                 # enabled (disable failed), say so loudly in the
                 # log instead of printing a false "left disabled".
                 '  if systemctl is-enabled --quiet '
                 'usbguard.service 2>/dev/null; then\n'
                 '    echo "WARNING: usbguard.service is still '
                 'enabled; disable it before rebooting: '
                 'sudo systemctl disable --now usbguard"\n'
                 '  else\n'
                 '    echo "USBGuard installed, service left disabled '
                 'until you generate a policy."\n'
                 '  fi\n'
                 'fi\n',
                 "dhb-welcome", "1" if need_i386 else "0",
                 "1" if "usbguard" in getattr(
                     self, "selected_bundle_ids", set()) else "0"]
                + packages)
        else:
            self.run_flatpak_stage()

    def run_flatpak_stage(self):
        _, flatpaks, _, _, _ = self.plan
        if not flatpaks:
            self.install_done(True)
            return
        self.stage = "flatpak"
        self.stage_label.setText(self.tr("stage_flatpak"))
        # Add the Flathub user remote here too, not only in the
        # launcher, so a direct dhb_welcome.py run cannot fail with
        # "remote flathub not found". Ids are validated argv.
        self.run_process(
            "/bin/bash",
            ["-c",
             'set -e\n'
             'flatpak remote-add --user --if-not-exists flathub '
             'https://dl.flathub.org/repo/flathub.flatpakrepo\n'
             'flatpak install --user -y flathub "$@"\n',
             "dhb-welcome"] + flatpaks)

    def run_process(self, program, args):
        self.process = QProcess(self)
        self.process.setProcessChannelMode(
            QProcess.ProcessChannelMode.MergedChannels)
        self.process.readyReadStandardOutput.connect(self.on_output)
        self.process.finished.connect(self.on_finished)
        # Only a failed start is terminal here; other errors still
        # deliver finished(), and treating them as failure would
        # orphan a still-running apt/flatpak process.
        self.process.errorOccurred.connect(self.on_process_error)
        self.process.start(program, args)

    def on_process_error(self, error):
        if error == QProcess.ProcessError.FailedToStart:
            self.on_finished(-1, None)

    def on_output(self):
        text = bytes(self.process.readAllStandardOutput()).decode(
            "utf-8", "replace")
        if not text:
            return
        self.log_fh.write(text)
        self.log_fh.flush()
        self.log_view.appendPlainText(text.rstrip("\n"))
        if self.stage == "apt":
            self.stage_label.setText(self.tr("stage_apt"))

    def on_finished(self, exit_code, _status):
        if self.process is None:
            return
        self.on_output()
        self.process = None
        if exit_code != 0:
            self.install_done(False)
        elif self.stage == "apt":
            self.run_flatpak_stage()
        else:
            self.install_done(True)

    def install_done(self, ok):
        self.installing = False
        if self.log_fh is not None:
            self.log_fh.close()
            self.log_fh = None
        if ok:
            self.finished_ok = True
            mark_done()
            body = self.tr("done_body")
            post = bundle_notes(
                self.bundles,
                getattr(self, "selected_bundle_ids", set()),
                self.lang, "post_install")
            if post:
                body += "\n\n" + post
            self.show_page(self.simple_page(
                self.tr("done_title"), body,
                [(self.tr("close"), True, self.close)]))
        else:
            tail = ""
            try:
                with open(LOG, encoding="utf-8", errors="replace") as fh:
                    tail = "\n".join(fh.read().splitlines()[-8:])
            except OSError:
                pass
            body = self.tr("failed_body").format(log=LOG)
            if tail:
                body += "\n\n" + tail
            self.show_page(self.simple_page(
                self.tr("failed_title"), body,
                [(self.tr("close"), False, self.close),
                 (self.tr("retry"), True, self.start_install)]))

    # -- skip / close ---------------------------------------------------
    def skip(self):
        mark_done()
        self.finished_ok = True
        self.close()

    def closeEvent(self, event):
        if self.installing:
            QMessageBox.information(self, self.tr("window"),
                                    self.tr("installing_close"))
            event.ignore()
            return
        if self.finished_ok:
            event.accept()
            return
        answer = QMessageBox.question(
            self, self.tr("skip_q_title"), self.tr("skip_q_body"))
        if answer == QMessageBox.StandardButton.Yes:
            mark_done()
            event.accept()
        else:
            event.ignore()


def detect_lang():
    # English is the default UI language (Youness, 2026-12-18) even
    # on an Arabic locale; Arabic is one tap away in the EN/AR
    # toggle, or explicit via --lang=ar. Never locale-derived.
    return "en"


def main(argv):
    lang = detect_lang()
    args = [a for a in argv[1:] if a != "--force"]
    if "--lang=ar" in args:
        lang = "ar"
    elif "--lang=en" in args:
        lang = "en"
    app = QApplication(argv)
    app.setApplicationName("dhb-welcome")
    app.setStyleSheet(STYLE)
    font = QFont()
    font.setFamilies(["Noto Sans", "Noto Sans Arabic", "sans-serif"])
    font.setPointSize(11)
    app.setFont(font)
    try:
        bundles = load_bundles()
    except (OSError, ValueError) as exc:
        QMessageBox.critical(
            None, "DHB Welcome",
            "Bundle list could not be loaded. / "
            "تعذّر تحميل قائمة الحزم.\n\n" + str(exc))
        return 1
    window = WelcomeWindow(bundles, lang)
    # Fit smaller VM screens instead of opening partly off-screen.
    screen = app.primaryScreen()
    if screen is not None:
        avail = screen.availableGeometry()
        window.resize(min(1180, avail.width()), min(780, avail.height()))
    window.show()
    return app.exec()


if __name__ == "__main__":
    sys.exit(main(sys.argv))
