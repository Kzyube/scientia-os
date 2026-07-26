#!/usr/bin/env python3
"""
Scientia Hub — First-boot welcome application for Scientia OS.
Python 3 · GTK 4 · Libadwaita
"""

from __future__ import annotations

import os
import subprocess
import sys
from pathlib import Path

import gi

gi.require_version("Gtk", "4.0")
gi.require_version("Adw", "1")
from gi.repository import Adw, Gio, Gdk, GLib, Gtk, Pango  # noqa: E402

APP_ID = "org.scientia.Hub"
FLAG_DIR = Path.home() / ".config" / "scientia"
FLAG_FILE = FLAG_DIR / "hub-first-boot-complete"
AUTOSTART_FILE = (
    Path.home() / ".config" / "autostart" / "scientia-hub.desktop"
)
DOCS_DIR = Path("/usr/share/scientia-hub/docs")
CALAMARES_BIN = "/usr/bin/calamares"


# ---------------------------------------------------------------------------
# Offline documentation corpus (bundled under /usr/share/scientia-hub/docs/)
# ---------------------------------------------------------------------------
BUILTIN_DOCS: dict[str, tuple[str, str]] = {
    "quickstart": (
        "Quick Start",
        """# Scientia OS Quick Start

Welcome aboard. Scientia is a minimal Ubuntu core tuned for student laptops.

## First steps
1. Connect to Wi-Fi from the system tray.
2. Run system updates:
   sudo apt update && sudo apt upgrade -y
3. Open Terminal (Super+T) and verify your course pack tools installed correctly.

## Live session vs installed system
• You are currently in a **Live USB** session if you have not installed yet.
• Use **Install Scientia OS** from this Hub or the desktop shortcut to persist changes.
• Reboot after installation and remove the USB when prompted.

## Performance tips
• Use `htop` to watch RAM — Scientia ships without tracker indexing daemons.
• Enable TLP for battery savings: `sudo tlp start`
• Prefer `apt` over Snap for additional software to keep the system lean.
""",
    ),
    "terminal": (
        "Terminal Workflows",
        """# Essential Terminal Workflows

## Package management (APT)
sudo apt update                     # Refresh package index
sudo apt upgrade -y                 # Apply security updates
sudo apt install <package>          # Install software
sudo apt remove <package>           # Remove (keep configs)
sudo apt purge <package>            # Remove including configs
sudo apt autoremove -y              # Clean orphaned dependencies
apt search <keyword>                # Search available packages

## Files & navigation
ls -lah                             # Detailed directory listing
cd ~/Projects                       # Change directory
mkdir -p src/tests                  # Create nested folders
cp -r src backup/src                # Recursive copy
mv oldname newname                  # Rename / move
find . -name "*.py" -type f         # Locate files

## Permissions & services
chmod +x script.sh                  # Make executable
systemctl --user status             # Check user services
journalctl -xe                      # Recent system log entries
""",
    ),
    "git": (
        "Git Workflows",
        """# Essential Git Workflows

## Repository setup
git init
git add .
git commit -m "Initial commit"

## Branching
git branch feature/login
git switch feature/login            # or: git checkout feature/login
git merge main

## Remote sync
git remote add origin git@github.com:you/project.git
git fetch origin
git pull origin main
git push -u origin feature/login

## Inspection
git status
git log --oneline --graph --all
git diff HEAD~1

## Undo helpers
git restore <file>                  # Discard unstaged changes
git reset --soft HEAD~1             # Undo last commit, keep changes staged
""",
    ),
    "docker": (
        "Docker & Containers",
        """# Docker on Scientia OS

Your Full-Stack course pack installs Docker from Ubuntu repositories.

## Post-install (once)
sudo usermod -aG docker $USER
newgrp docker                       # Refresh group membership

## Daily commands
docker ps                           # Running containers
docker images                       # Local images
docker compose up -d                # Start compose stack
docker compose down                 # Stop stack
docker logs -f <container>          # Stream logs

## Build & run
docker build -t myapp:dev .
docker run --rm -p 8080:8080 myapp:dev
""",
    ),
    "security": (
        "Security Toolkit",
        """# Cybersecurity Course Pack Tools

## Network discovery
nmap -sn 192.168.1.0/24             # Host discovery (LAN)
nmap -sV -O target                  # Service & OS fingerprint

## Traffic analysis
sudo wireshark                      # GUI packet inspector

## Web assessment (authorized targets only)
dirb http://target/                 # Directory brute force
sqlmap -u "http://target/page?id=1" # SQL injection testing

⚠ Use these tools only on systems you own or have explicit written permission to test.
""",
    ),
}


def mark_first_boot_complete() -> None:
    FLAG_DIR.mkdir(parents=True, exist_ok=True)
    FLAG_FILE.write_text("1\n", encoding="utf-8")
    if AUTOSTART_FILE.is_file():
        AUTOSTART_FILE.unlink(missing_ok=True)


def should_run_first_boot() -> bool:
    if os.environ.get("SCIENTIA_HUB_FORCE") == "1":
        return True
    return not FLAG_FILE.is_file()


def load_doc_sections() -> dict[str, tuple[str, str]]:
    sections = dict(BUILTIN_DOCS)
    if DOCS_DIR.is_dir():
        for path in sorted(DOCS_DIR.glob("*.md")):
            key = path.stem
            if key not in sections:
                sections[key] = (path.stem.replace("-", " ").title(), path.read_text())
    return sections


class DocumentationWindow(Adw.Window):
    """Secondary window with sidebar navigation for offline guides."""

    def __init__(self, parent: Gtk.Window) -> None:
        super().__init__(transient_for=parent, modal=True)
        self.set_title("Scientia Documentation")
        self.set_default_size(820, 560)

        toolbar = Adw.ToolbarView()
        header = Adw.HeaderBar()
        toolbar.add_top_bar(header)

        sections = load_doc_sections()
        stack = Adw.ViewStack()

        list_box = Gtk.ListBox()
        list_box.add_css_class("navigation-sidebar")
        list_box.set_selection_mode(Gtk.SelectionMode.SINGLE)

        for key, (title, _body) in sections.items():
            row = Adw.ActionRow(title=title)
            row.set_name(key)
            list_box.append(row)

        scroll = Gtk.ScrolledWindow()
        scroll.set_policy(Gtk.PolicyType.NEVER, Gtk.PolicyType.AUTOMATIC)
        scroll.set_child(list_box)

        text_view = Gtk.TextView()
        text_view.set_editable(False)
        text_view.set_wrap_mode(Gtk.WrapMode.WORD)
        text_view.set_monospace(True)
        text_view.set_left_margin(24)
        text_view.set_right_margin(24)
        text_view.set_top_margin(20)
        text_view.set_bottom_margin(20)
        text_buffer = text_view.get_buffer()

        doc_scroll = Gtk.ScrolledWindow()
        doc_scroll.set_vexpand(True)
        doc_scroll.set_hexpand(True)
        doc_scroll.set_child(text_view)

        split = Adw.NavigationSplitView()
        sidebar_page = Adw.NavigationPage.new(scroll, "Guides")
        content_page = Adw.NavigationPage.new(doc_scroll, "Content")
        split.set_sidebar(sidebar_page)
        split.set_content(content_page)

        def show_section(_listbox: Gtk.ListBox, row: Adw.ActionRow | None) -> None:
            if row is None:
                return
            key = row.get_name()
            _title, body = sections[key]
            text_buffer.set_text(body, -1)

        list_box.connect("row-selected", show_section)

        first_row = list_box.get_row_at_index(0)
        if first_row is not None:
            list_box.select_row(first_row)

        toolbar.set_content(split)
        self.set_content(toolbar)


class ScientiaHub(Adw.Application):
    def __init__(self) -> None:
        super().__init__(
            application_id=APP_ID,
            flags=Gio.ApplicationFlags.FLAGS_NONE,
        )

    def do_activate(self) -> None:
        win = Adw.ApplicationWindow(application=self, title="Scientia Hub")
        win.set_default_size(960, 640)
        win.connect("close-request", self._on_close)

        toolbar = Adw.ToolbarView()
        header = Adw.HeaderBar()
        toolbar.add_top_bar(header)

        stack = Adw.ViewStack()

        # --- Vision ---
        vision = Adw.StatusPage()
        vision.set_icon_name("applications-science-symbolic")
        vision.set_title("Built for students, not sponsors")
        vision.set_description(
            "Scientia OS is a bloat-free Ubuntu core engineered for university "
            "workloads. No pre-installed trialware, no background indexers "
            "stealing RAM — just a responsive desktop ready for code, containers, "
            "and security labs from day one."
        )
        stack.add_titled_with_icon(vision, "vision", "Vision", "emblem-system-symbolic")

        # --- Course packs overview ---
        features_box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=20)
        features_box.set_margin_top(32)
        features_box.set_margin_bottom(32)
        features_box.set_margin_start(48)
        features_box.set_margin_end(48)

        heading = Gtk.Label(label="Dynamic Course Packs")
        heading.add_css_class("title-1")
        heading.set_halign(Gtk.Align.START)
        features_box.append(heading)

        packs = [
            (
                "Full-Stack Architecture",
                "MongoDB, Node.js, Python 3, OpenJDK, Docker, Git, and build-essential — "
                "selected during installation for reliable practical systems work.",
                "applications-engineering-symbolic",
            ),
            (
                "Cybersecurity & Testing",
                "Wireshark, Nmap, SQLmap, and Dirb — the Kali-standard assessment "
                "baseline for authorized lab environments.",
                "network-workgroup-symbolic",
            ),
            (
                "Engineering & Architecture",
                "FreeCAD and Octave for mechanical design and numerical computation.",
                "applications-science-symbolic",
            ),
        ]

        list_box = Gtk.ListBox()
        list_box.add_css_class("boxed-list")
        list_box.set_selection_mode(Gtk.SelectionMode.NONE)

        for title, subtitle, icon in packs:
            row = Adw.ActionRow(title=title, subtitle=subtitle)
            img = Gtk.Image.new_from_icon_name(icon)
            row.add_prefix(img)
            list_box.append(row)

        features_box.append(list_box)
        stack.add_titled_with_icon(
            features_box, "packs", "Course Packs", "folder-download-symbolic"
        )

        # --- Launch / actions ---
        action_box = Gtk.Box(
            orientation=Gtk.Orientation.VERTICAL,
            spacing=28,
            halign=Gtk.Align.CENTER,
            valign=Gtk.Align.CENTER,
        )

        action_title = Gtk.Label(label="Ready when you are")
        action_title.add_css_class("title-1")
        action_box.append(action_title)

        action_sub = Gtk.Label(
            label="Install to disk from the live session, or browse offline guides."
        )
        action_sub.add_css_class("dim-label")
        action_box.append(action_sub)

        btn_row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=16)

        install_btn = Gtk.Button(label="Install Scientia OS")
        install_btn.add_css_class("pill")
        install_btn.add_css_class("suggested-action")
        install_btn.set_size_request(220, 48)
        install_btn.connect("clicked", self._launch_installer)

        docs_btn = Gtk.Button(label="Open Documentation")
        docs_btn.add_css_class("pill")
        docs_btn.set_size_request(220, 48)
        docs_btn.connect("clicked", lambda _b: DocumentationWindow(win).present())

        btn_row.append(install_btn)
        btn_row.append(docs_btn)
        action_box.append(btn_row)

        live_note = Gtk.Label(
            label="Live session detected — installation writes to your internal drive."
        )
        live_note.add_css_class("caption")
        live_note.add_css_class("warning")
        action_box.append(live_note)

        stack.add_titled_with_icon(
            action_box, "launch", "Launch", "media-playback-start-symbolic"
        )

        switcher = Adw.ViewSwitcher(stack=stack, policy=Adw.ViewSwitcherPolicy.WIDE)
        header.set_title_widget(switcher)

        toolbar.set_content(stack)
        win.set_content(toolbar)
        win.present()

    @staticmethod
    def _on_close(_window: Adw.ApplicationWindow) -> bool:
        mark_first_boot_complete()
        return False

    @staticmethod
    def _launch_installer(_button: Gtk.Button) -> None:
        if not Path(CALAMARES_BIN).is_file():
            dialog = Adw.MessageDialog(
                transient_for=None,
                heading="Installer not found",
                body=(
                    f"{CALAMARES_BIN} is unavailable. "
                    "If you are already running an installed system, "
                    "re-run the live ISO to install Scientia OS."
                ),
            )
            dialog.add_response("ok", "OK")
            dialog.set_default_response("ok")
            dialog.set_modal(True)
            dialog.present()
            return
        subprocess.Popen(["sudo", "-E", CALAMARES_BIN])


def main() -> int:
    if not should_run_first_boot():
        return 0

    Adw.init()
    css = Gtk.CssProvider()
    css.load_from_data(
        b"""
        window {
            background-color: #11111b;
        }
        .warning {
            color: #fab387;
        }
        """
    )
    display = Gdk.Display.get_default()
    if display is not None:
        Gtk.StyleContext.add_provider_for_display(
            display,
            css,
            Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION,
        )

    app = ScientiaHub()
    return app.run(sys.argv)


if __name__ == "__main__":
    sys.exit(main())
