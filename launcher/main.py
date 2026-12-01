"""Oak & Iron portable launcher. GPL-3.0-or-later."""
from pathlib import Path
import ipaddress
import json
import os
import re
import subprocess
import sys
import tempfile
import tkinter as tk
from tkinter import ttk, messagebox

GAME_ID = "oak_and_iron"
ROOT = Path(sys.executable if getattr(sys, "frozen", False) else __file__).resolve().parent
ENGINE = ROOT / "engine"
WORLD_ROOT = ENGINE / "worlds"
CONFIG = ENGINE / "minetest.conf"
PREFS = ROOT / "launcher-settings.json"
BG, PANEL, GOLD, FG = "#17231c", "#26382d", "#d9b986", "#f2e6cd"


def executable():
    for name in ("luanti", "minetest"):
        path = ENGINE / "bin" / (name + (".exe" if os.name == "nt" else ""))
        if path.is_file():
            return path
    raise FileNotFoundError("Bundled engine missing. Extract the complete Oak & Iron package.")


def world_path(name):
    name = name.strip()
    if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9 _-]{0,47}", name):
        raise ValueError("World name: 1–48 letters, numbers, spaces, underscores or hyphens.")
    if name.split(".")[0].upper() in {"CON", "PRN", "AUX", "NUL", *(f"COM{i}" for i in range(1,10)), *(f"LPT{i}" for i in range(1,10))}:
        raise ValueError("Choose another world name.")
    path = WORLD_ROOT / name
    if path.is_symlink() or path.resolve().parent != WORLD_ROOT.resolve():
        raise ValueError("Invalid world path.")
    if path.exists():
        meta = path / "world.mt"
        if not meta.is_file():
            if any(path.iterdir()):
                raise ValueError("Existing directory is not a recognized world.")
        else:
            settings = dict(line.split("=", 1) for line in meta.read_text(encoding="utf-8").splitlines()
                            if "=" in line and not line.lstrip().startswith("#"))
            game = next((v.strip() for k,v in settings.items() if k.strip()=="gameid"), "")
            if game != GAME_ID:
                raise ValueError("This world belongs to a different game. Do not migrate it without a backup.")
    return path


def endpoint(host, port, player):
    host, player = host.strip(), player.strip()
    if not host or len(host) > 253 or host.startswith("-"):
        raise ValueError("Enter a server hostname or IP address.")
    try:
        ipaddress.ip_address(host)
    except ValueError:
        if not re.fullmatch(r"[A-Za-z0-9](?:[A-Za-z0-9.-]*[A-Za-z0-9])?", host):
            raise ValueError("Enter a hostname or IP without a protocol or port.")
    if not re.fullmatch(r"[A-Za-z0-9_-]{1,20}", player):
        raise ValueError("Player name: 1–20 letters, digits, underscores or hyphens.")
    if not port.isascii() or not port.isdecimal() or not 1 <= int(port) <= 65535:
        raise ValueError("Port must be between 1 and 65535.")
    return host, str(int(port)), player


def command(mode, world="", host="", port="30000", player="", password_file=None):
    exe = executable()
    if not (ENGINE / "games" / GAME_ID / "game.conf").is_file():
        raise FileNotFoundError("Oak & Iron game files are missing from the package.")
    base = [str(exe), "--config", str(CONFIG)]
    if mode == "solo":
        return base + ["--go", "--gameid", GAME_ID, "--world", str(world_path(world))]
    if mode == "join":
        host, port, player = endpoint(host, port, player)
        args = base + ["--go", "--address", host, "--port", port, "--name", player]
        if password_file:
            args += ["--password-file", str(password_file)]
        return args
    raise ValueError("Unknown launch mode.")


def load_prefs():
    try:
        data = json.loads(PREFS.read_text(encoding="utf-8"))
        return data if isinstance(data, dict) else {}
    except (OSError, ValueError):
        return {}


def save_prefs(data):
    with tempfile.NamedTemporaryFile(mode="w", encoding="utf-8", dir=ROOT, delete=False) as f:
        path = Path(f.name)
        try:
            json.dump(data, f, indent=2)
        except Exception:
            path.unlink(missing_ok=True)
            raise
    try:
        os.replace(path, PREFS)
    finally:
        path.unlink(missing_ok=True)


def ensure_config():
    CONFIG.parent.mkdir(parents=True, exist_ok=True)
    CONFIG.touch(exist_ok=True)


class Launcher(tk.Tk):
    def __init__(self):
        super().__init__()
        self.title("Oak & Iron")
        self.geometry("620x560")
        self.minsize(560, 530)
        self.configure(bg=BG)
        self.protocol("WM_DELETE_WINDOW", self.close)
        self.child = None
        self.secret = None
        prefs = load_prefs()
        def pref(key, default):
            val = prefs.get(key, default)
            return val if isinstance(val, str) else default
        self.world = tk.StringVar(value=pref("world", "My World"))
        self.host = tk.StringVar(value=pref("host", "localhost"))
        self.port = tk.StringVar(value=pref("port", "30000"))
        self.player = tk.StringVar(value=pref("player", ""))
        self.password = tk.StringVar()
        self.status = tk.StringVar(value="Ready to play")
        style = ttk.Style(self)
        style.theme_use("clam")
        style.configure("TNotebook", background=BG, borderwidth=0)
        style.configure("TNotebook.Tab", background=PANEL, foreground=FG, padding=(20,10))
        style.map("TNotebook.Tab", background=[("selected", GOLD)], foreground=[("selected", BG)])
        style.configure("TFrame", background=PANEL)
        style.configure("TLabel", background=PANEL, foreground=FG)
        style.configure("TButton", padding=10)
        tk.Label(self, text="OAK & IRON", bg=BG, fg=GOLD,
                 font=("Georgia", 32, "bold")).pack(pady=(26,3))
        tk.Label(self, text="DEVELOPMENT BUILD", bg=BG, fg=FG,
                 font=("TkDefaultFont", 10)).pack(pady=(0,22))
        tabs = ttk.Notebook(self)
        tabs.pack(fill="both", expand=True, padx=30)
        solo, multi, tools = [ttk.Frame(tabs, padding=18) for _ in range(3)]
        for tab, title in ((solo,"Singleplayer"), (multi,"Multiplayer"), (tools,"Tools")):
            tabs.add(tab, text=title)
        ttk.Label(solo, text="Choose or create a local world").pack(anchor="w")
        worlds = sorted(p.name for p in WORLD_ROOT.glob("*") if p.is_dir() and (p/"world.mt").is_file())
        ttk.Combobox(solo, textvariable=self.world, values=worlds).pack(fill="x", pady=10)
        self.buttons = []
        self.add_button(solo, "Play world", lambda: self.launch("solo"))
        ttk.Label(solo, text="A new name creates a new world. Existing worlds are never deleted.",
                  wraplength=480).pack(anchor="w", pady=15)
        for label, variable, secret in (("Server address",self.host,False),("UDP port",self.port,False),
                                       ("Player name",self.player,False),("Password (optional)",self.password,True)):
            row = ttk.Frame(multi)
            row.pack(fill="x", pady=4)
            ttk.Label(row,text=label,width=23).pack(side="left")
            ttk.Entry(row,textvariable=variable,show="*" if secret else "").pack(side="left",fill="x",expand=True)
        self.add_button(multi, "Join server", lambda: self.launch("join"))
        ttk.Label(multi,text="Passwords are not saved in launcher preferences.",wraplength=480).pack(anchor="w",pady=8)
        ttk.Label(tools,text="Worlds, engine configuration and logs live in the portable engine folder.",
                  wraplength=470).pack(anchor="w",pady=8)
        self.add_button(tools,"Open game data folder",self.open_data)
        ttk.Label(tools,text="For advanced graphics and controls, edit engine/minetest.conf while the game is closed. Dedicated server hosting is documented in the bundled guide.",wraplength=470).pack(anchor="w",pady=12)
        tk.Label(self,textvariable=self.status,bg=BG,fg=FG,wraplength=550).pack(pady=16)
        self.after(300,self.poll)

    def add_button(self, parent, label, callback):
        b = ttk.Button(parent,text=label,command=callback)
        b.pack(fill="x",pady=8)
        self.buttons.append(b)

    def open_data(self):
        try:
            if not ENGINE.is_dir():
                raise FileNotFoundError("Engine directory not found.")
            if os.name == "nt":
                os.startfile(str(ENGINE))
            else:
                subprocess.Popen(["xdg-open",str(ENGINE)])
        except OSError as e:
            messagebox.showerror("Oak & Iron",str(e),parent=self)

    def launch(self, mode):
        if self.child is not None:
            return
        try:
            args = command(mode,self.world.get(),self.host.get(),self.port.get(),self.player.get())
            if mode == "join" and self.password.get():
                # Luanti reads the first line. Never expose a password as a command-line argument.
                self.secret = tempfile.TemporaryDirectory(prefix="oak-iron-auth-")
                file = Path(self.secret.name) / "password"
                fd = os.open(file, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
                with os.fdopen(fd, "w", encoding="utf-8") as f:
                    f.write(self.password.get() + "\n")
                args += ["--password-file",str(file)]
            self.password.set("")
            ensure_config()
            save_prefs({"world":self.world.get(),"host":self.host.get(),"port":self.port.get(),"player":self.player.get()})
            WORLD_ROOT.mkdir(parents=True,exist_ok=True)
            # Preserve the engine's native log, and avoid running commands through a shell.
            self.child = subprocess.Popen(args,cwd=ENGINE)
            self.status.set("Oak & Iron is running. Exit the game normally to return.")
            for b in self.buttons:
                b.state(["disabled"])
        except (OSError, ValueError) as e:
            self.password.set("")
            self.cleanup()
            messagebox.showerror("Could not start Oak & Iron",str(e),parent=self)

    def cleanup(self):
        if self.secret:
            try:
                self.secret.cleanup()
            except OSError:
                self.status.set("Could not remove temporary authentication file.")
            self.secret = None

    def poll(self):
        if self.child is not None and self.child.poll() is not None:
            result = self.child.returncode
            self.child = None
            self.status.set("Ready to play" if result == 0 else f"Game exited ({result}). See engine/debug.txt.")
            self.cleanup()
            for b in self.buttons:
                b.state(["!disabled"])
        self.after(300,self.poll)

    def close(self):
        if self.child is not None and self.child.poll() is None:
            messagebox.showinfo("Oak & Iron","Exit the game normally before closing the launcher.",parent=self)
            return
        self.cleanup()
        self.destroy()


if __name__ == "__main__":
    Launcher().mainloop()
