"""Oak & Iron portable launcher. GPL-3.0-or-later."""
from pathlib import Path
import ipaddress
import json
import os
import re
import signal
import socket
import subprocess
import sys
import tempfile
import time
# The shipped entry point opens Luanti's native menu, not the legacy Tk UI.
# Keep the legacy UI available when Tk is installed without making it a
# prerequisite for native startup or importing the non-GUI helpers.
try:
    import tkinter as tk
    from tkinter import ttk, messagebox
except ImportError:
    tk = ttk = messagebox = None

GAME_ID = "oak_and_iron"
MAPGENS = ("v7", "valleys", "carpathian", "v5", "flat", "fractal", "singlenode", "v6")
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


def list_worlds():
    """Return recognized Oak & Iron worlds from disk, sorted for display."""
    if not WORLD_ROOT.is_dir():
        return []
    found = []
    root = WORLD_ROOT.resolve()
    for path in WORLD_ROOT.iterdir():
        if path.is_symlink() or not path.is_dir():
            continue
        try:
            if path.resolve().parent != root:
                continue
            meta = path / "world.mt"
            if not meta.is_file():
                continue
            settings = {}
            for line in meta.read_text(encoding="utf-8").splitlines():
                if "=" in line and not line.lstrip().startswith("#"):
                    key, value = line.split("=", 1)
                    settings[key.strip()] = value.strip()
            if settings.get("gameid") == GAME_ID:
                found.append(path.name)
        except (OSError, UnicodeError):
            continue
    return sorted(found, key=str.casefold)


def world_creation_config(base_config, seed, mapgen):
    """Build an isolated config for initializing one new world."""
    if mapgen not in MAPGENS:
        raise ValueError("Choose a supported map generation type.")
    seed = seed.strip()
    if len(seed) > 64 or (seed and not re.fullmatch(r"[A-Za-z0-9 _-]+", seed)):
        raise ValueError("Seed: leave blank for random, or use up to 64 letters, digits, spaces, underscores or hyphens.")
    base_config = base_config or ""
    separator = "" if not base_config else ("\n" if base_config.endswith("\n") else "\n\n")
    settings = (
        "mg_name = " + mapgen + "\n"
        + ("fixed_map_seed = " + seed if seed else "fixed_map_seed =") + "\n"
        "bind_address = 127.0.0.1\n"
        "server_announce = false\n"
    )
    return base_config + separator + settings


def world_creation_command(name, config_file, port):
    world = world_path(name)
    if world.exists():
        raise ValueError("A world with that name already exists.")
    if not isinstance(port, int) or not 1 <= port <= 65535:
        raise ValueError("World creation requires a valid local UDP port.")
    if not (ENGINE / "games" / GAME_ID / "game.conf").is_file():
        raise FileNotFoundError("Oak & Iron game files are missing from the package.")
    return [
        str(executable()), "--server", "--config", str(config_file),
        "--gameid", GAME_ID, "--world", str(world), "--port", str(port),
    ]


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


def native_menu_command():
    """Open the bundled engine's actual main menu, with Oak & Iron available."""
    exe = executable()
    if not (ENGINE / "games" / GAME_ID / "game.conf").is_file():
        raise FileNotFoundError("Oak & Iron game files are missing from the package.")
    return [str(exe), "--config", str(CONFIG), "--gameid", GAME_ID]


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


class Launcher(tk.Tk if tk is not None else object):
    def __init__(self):
        if tk is None:
            raise RuntimeError("The legacy launcher UI requires Tkinter.")
        super().__init__()
        self.title("Oak & Iron")
        self.geometry("620x560")
        self.minsize(560, 530)
        self.configure(bg=BG)
        self.protocol("WM_DELETE_WINDOW", self.close)
        self.child = None
        self.creation_job = None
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
        ttk.Label(solo, text="Your worlds").pack(anchor="w")
        self.buttons = []
        world_area = ttk.Frame(solo)
        world_area.pack(fill="both", expand=True, pady=(8, 5))
        self.world_canvas = tk.Canvas(world_area, bg=PANEL, bd=0, highlightthickness=0)
        world_scroll = ttk.Scrollbar(world_area, orient="vertical", command=self.world_canvas.yview)
        self.world_canvas.configure(yscrollcommand=world_scroll.set)
        self.world_canvas.pack(side="left", fill="both", expand=True)
        world_scroll.pack(side="right", fill="y")
        self.world_list = ttk.Frame(self.world_canvas)
        self.world_list_window = self.world_canvas.create_window((0, 0), window=self.world_list, anchor="nw")
        self.world_list.bind("<Configure>", self.update_world_scrollregion)
        self.world_canvas.bind("<Configure>", lambda event: self.world_canvas.itemconfigure(self.world_list_window, width=event.width))
        self.world_play_buttons = []
        self.create_button = self.add_button(solo, "Create a world", self.open_create_world)
        self.refresh_worlds()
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
        return b

    def update_world_scrollregion(self, _event=None):
        self.world_canvas.configure(scrollregion=self.world_canvas.bbox("all"))

    def refresh_worlds(self):
        for button in self.world_play_buttons:
            if button in self.buttons:
                self.buttons.remove(button)
            button.destroy()
        self.world_play_buttons.clear()
        for child in self.world_list.winfo_children():
            child.destroy()
        worlds = list_worlds()
        if not worlds:
            ttk.Label(self.world_list, text="No worlds yet. Create one to get started.").pack(anchor="w", padx=8, pady=8)
        for name in worlds:
            button = self.add_button(
                self.world_list, f"Play  •  {name}",
                lambda world=name: self.launch("solo", world_name=world),
            )
            self.world_play_buttons.append(button)
        self.update_world_scrollregion()

    def open_create_world(self):
        if self.child is not None or self.creation_job is not None:
            return
        dialog = tk.Toplevel(self)
        dialog.title("Create a world")
        dialog.transient(self)
        dialog.resizable(False, False)
        form = ttk.Frame(dialog, padding=18)
        form.pack(fill="both", expand=True)
        name = tk.StringVar()
        seed = tk.StringVar()
        mapgen = tk.StringVar(value="v7")
        ttk.Label(form, text="World name").grid(row=0, column=0, sticky="w", pady=5)
        name_entry = ttk.Entry(form, textvariable=name, width=34)
        name_entry.grid(row=0, column=1, sticky="ew", pady=5)
        ttk.Label(form, text="Seed (optional)").grid(row=1, column=0, sticky="w", pady=5)
        ttk.Entry(form, textvariable=seed, width=34).grid(row=1, column=1, sticky="ew", pady=5)
        ttk.Label(form, text="Leave blank for a random seed.").grid(row=2, column=1, sticky="w", pady=(0, 8))
        ttk.Label(form, text="Map generation").grid(row=3, column=0, sticky="w", pady=5)
        ttk.Combobox(form, textvariable=mapgen, values=MAPGENS, state="readonly", width=31).grid(
            row=3, column=1, sticky="ew", pady=5
        )
        form.columnconfigure(1, weight=1)

        def submit():
            try:
                self.start_world_creation(name.get(), seed.get(), mapgen.get(), dialog)
            except (OSError, ValueError) as error:
                messagebox.showerror("Could not create world", str(error), parent=dialog)
                name_entry.focus_set()

        ttk.Button(form, text="Create", command=submit).grid(row=4, column=1, sticky="e", pady=(12, 0))
        dialog.bind("<Return>", lambda _event: submit())
        dialog.grab_set()
        name_entry.focus_set()

    def start_world_creation(self, name, seed, mapgen, dialog):
        world = world_path(name)
        if world.exists():
            raise ValueError("A world with that name already exists.")
        base_config = CONFIG.read_text(encoding="utf-8") if CONFIG.is_file() else ""
        config_text = world_creation_config(base_config, seed, mapgen)
        WORLD_ROOT.mkdir(parents=True, exist_ok=True)
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as probe:
            probe.bind(("127.0.0.1", 0))
            port = probe.getsockname()[1]
        tempdir = tempfile.TemporaryDirectory(prefix="oak-iron-world-create-")
        log_stream = None
        try:
            config_path = Path(tempdir.name) / "creation.conf"
            config_path.write_text(config_text, encoding="utf-8")
            log_path = Path(tempdir.name) / "engine.log"
            args = world_creation_command(name, config_path, port)
            log_stream = log_path.open("wb")
            process_options = {"cwd": ENGINE, "stdout": log_stream, "stderr": subprocess.STDOUT}
            if os.name == "nt":
                process_options["creationflags"] = subprocess.CREATE_NEW_PROCESS_GROUP
            else:
                process_options["start_new_session"] = True
            process = subprocess.Popen(args, **process_options)
        except Exception:
            if log_stream is not None:
                log_stream.close()
            tempdir.cleanup()
            raise
        self.creation_job = {
            "process": process,
            "tempdir": tempdir,
            "log_stream": log_stream,
            "log_path": log_path,
            "name": name.strip(),
            "ready": False,
            "error": None,
            "stage": "starting",
            "deadline": time.monotonic() + 60,
        }
        dialog.destroy()
        self.status.set("Creating the world. This can take a minute; it will not launch automatically.")
        self.set_buttons_enabled(False)

    def request_creation_stop(self, job):
        process = job["process"]
        try:
            if os.name == "nt":
                process.send_signal(signal.CTRL_BREAK_EVENT)
            else:
                process.send_signal(signal.SIGINT)
        except (OSError, ValueError):
            try:
                process.terminate()
            except OSError:
                pass

    def finish_world_creation(self, job, success):
        try:
            job["log_stream"].close()
        except OSError:
            pass
        try:
            with job["log_path"].open("rb") as log:
                log.seek(max(0, job["log_path"].stat().st_size - 8192))
                log_tail = log.read().decode("utf-8", errors="replace").splitlines()[-16:]
        except OSError:
            log_tail = []
        name = job["name"]
        error = job["error"] or "The engine did not finish initializing the new world."
        job["tempdir"].cleanup()
        self.creation_job = None
        self.refresh_worlds()
        self.set_buttons_enabled(True)
        if success:
            self.world.set(name)
            self.status.set(f'World "{name}" created. Choose its Play button when you are ready.')
        else:
            self.status.set("World creation failed. See the error for engine details.")
            details = error + ("\n\n" + "\n".join(log_tail) if log_tail else "")
            messagebox.showerror("World creation failed", details, parent=self)

    def poll_world_creation(self):
        job = self.creation_job
        if job is None:
            return
        process = job["process"]
        now = time.monotonic()
        try:
            with job["log_path"].open("rb") as log:
                log.seek(max(0, job["log_path"].stat().st_size - 16384))
                output = log.read().decode("utf-8", errors="replace")
        except OSError:
            output = ""
        if job["stage"] == "starting":
            if 'Server for gameid="oak_and_iron" listening' in output:
                job["ready"] = True
                job["stage"] = "stopping"
                job["stop_time"] = now
                self.request_creation_stop(job)
            elif process.poll() is not None:
                job["error"] = f"Engine exited before the world was ready (code {process.returncode})."
                self.finish_world_creation(job, False)
            elif now >= job["deadline"]:
                job["error"] = "Timed out while waiting for the engine to initialize the world."
                job["stage"] = "stopping"
                job["stop_time"] = now
                self.request_creation_stop(job)
        elif job["stage"] == "stopping":
            if process.poll() is not None:
                success = job["ready"] and process.returncode == 0 and job["name"] in list_worlds()
                if not success and not job["error"]:
                    job["error"] = f"Engine exited during world creation (code {process.returncode})."
                self.finish_world_creation(job, success)
            elif now - job["stop_time"] >= 15:
                job["error"] = job["error"] or "The engine did not stop after initialization."
                job["stage"] = "terminating"
                job["stop_time"] = now
                process.terminate()
        elif job["stage"] == "terminating":
            if process.poll() is not None:
                self.finish_world_creation(job, False)
            elif now - job["stop_time"] >= 5:
                process.kill()
                job["stage"] = "killed"
        elif job["stage"] == "killed" and process.poll() is not None:
            self.finish_world_creation(job, False)

    def set_buttons_enabled(self, enabled):
        state = "!disabled" if enabled else "disabled"
        for button in self.buttons:
            button.state([state])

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

    def launch(self, mode, world_name=None):
        if self.child is not None or self.creation_job is not None:
            return
        try:
            target_world = world_name if world_name is not None else self.world.get()
            args = command(mode,target_world,self.host.get(),self.port.get(),self.player.get())
            if mode == "solo":
                self.world.set(target_world)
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
            self.set_buttons_enabled(False)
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
        self.poll_world_creation()
        if self.child is not None and self.child.poll() is not None:
            result = self.child.returncode
            self.child = None
            self.status.set("Ready to play" if result == 0 else f"Game exited ({result}). See engine/debug.txt.")
            self.cleanup()
            self.set_buttons_enabled(True)
        self.after(300,self.poll)

    def close(self):
        if self.creation_job is not None:
            messagebox.showinfo("Oak & Iron","Wait for world creation to finish before closing the launcher.",parent=self)
            return
        if self.child is not None and self.child.poll() is None:
            messagebox.showinfo("Oak & Iron","Exit the game normally before closing the launcher.",parent=self)
            return
        self.cleanup()
        self.destroy()


def start_native_menu():
    args = native_menu_command()
    ensure_config()
    return subprocess.run(args, cwd=ENGINE).returncode


def report_startup_error(error):
    """Report startup failures even without Tk or a graphical display."""
    detail = str(error)
    # Windowed frozen applications may have no stderr. Keep a local diagnostic
    # instead of relying exclusively on a GUI error dialog.
    try:
        (ROOT / "launcher-error.txt").write_text(detail + "\n", encoding="utf-8")
    except OSError:
        pass
    if sys.stderr is not None:
        print("Could not start Oak & Iron: " + detail, file=sys.stderr)
    if tk is not None:
        root = None
        try:
            root = tk.Tk()
            root.withdraw()
            messagebox.showerror("Could not start Oak & Iron", detail, parent=root)
        except tk.TclError:
            pass
        finally:
            if root is not None:
                try:
                    root.destroy()
                except tk.TclError:
                    pass


if __name__ == "__main__":
    try:
        sys.exit(start_native_menu())
    except (OSError, ValueError) as error:
        report_startup_error(error)
        sys.exit(1)
