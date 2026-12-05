"""Build a portable Oak & Iron distribution from a clean run-in-place Luanti package.

GPL-3.0-or-later. Run on the target operating system with PyInstaller installed.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
GAME = HERE.parent
ID = "oak_and_iron"
EXE = "OakAndIron" + (".exe" if os.name == "nt" else "")
# Luanti 5.18.0 builtins on which the adapted menu is based.
MENU_BASE_HASHES = {
    "fstk/tabview.lua": "6f4dc3258403df80cf45abcb47663b2d5b8cc015fec151a4a793912ae456b4d7",
    "common/settings/dlg_settings.lua": "63e5671bb6a61ff7cf47ef1eeb5c38ad0abbf770782bb57f53ad951e64fb6739",
    "mainmenu/init.lua": "903b001d914ce88f6264266616df8ab9ce65fc03acd1b988bc6b950c0d30bb5c",
    "mainmenu/tab_about.lua": "24f16f475c56ebbc8ab659babe40443369075f56775578b51738ec4dc716875d",
    "mainmenu/tab_local.lua": "33611e30c6737d9336996b4dc803cacdf54c97647b6627b1026a1f54646cee20",
    "mainmenu/tab_online.lua": "46dd9d792b168964f8625e588d734eed8b582e06ec69ad672c2004b58249d179",
    "mainmenu/tab_content.lua": "e9c7b3c616b0d420f1868daf8f1cd83553b3e9ec30b00234110bd2691b248d7d",
    "mainmenu/dlg_create_world.lua": "774a207af83b4864bd00c1a0cda9316ef1f286232ab2713312ed8c7d1c897926",
    "mainmenu/game_theme.lua": "89018968200cc7bf06a3bbc6918f10632d632d20d64d53a99fe050425304374d",
    "mainmenu/content/contentdb.lua": "59ae20f9bb0c20e4635fc4bc4fde505e5efe0d634a5948c87850a6258bdbc086",
    "mainmenu/content/dlg_contentdb.lua": "e99f9624b11dd4a430004546b308799496abffd1de39be32337729046193b0ea",
    "mainmenu/content/dlg_install.lua": "15bc490148b42cf297e78841972bb932e11f083167a7ff6fceef0e175a3eb74e",
    "mainmenu/content/pkgmgr.lua": "c6b2de2e178635d281a2ad95856d0f3e043b80f01ce520e88b22383778f438cb",
    "mainmenu/content/update_detector.lua": "91f8fcea7caea522406237b99b407f20f30a46efe065510f4bf4ec2dcc262d3a",
}


def copy_menu_overlay(builtin):
    """Overlay our Luanti 5.18 menu onto a staged, package-relative engine."""
    overlay = HERE / "menu_overlay"
    shutil.copytree(overlay, builtin, dirs_exist_ok=True,
                    ignore=lambda path, names: {"README.md"} if Path(path) == overlay else set())


def verify_staged_menu(builtin):
    """Record the intended stock-to-Oak builtin changes and verify staged files."""
    overlay = HERE / "menu_overlay"
    records = {}
    for source in sorted(overlay.rglob("*")):
        if not source.is_file():
            continue
        relative = source.relative_to(overlay).as_posix()
        if relative == "README.md":
            continue  # Overlay documentation is not an engine builtin.
        if relative not in MENU_BASE_HASHES:
            raise ValueError("Overlay lacks pinned upstream builtin hash: " + relative)
        staged = builtin / relative
        expected = digest(source)
        if not staged.is_file() or digest(staged) != expected:
            raise ValueError("Staged menu overlay differs from source: " + relative)
        records[relative] = {
            "upstream_sha256": MENU_BASE_HASHES[relative],
            "oak_and_iron_sha256": expected,
        }
    missing = set(MENU_BASE_HASHES) - set(records)
    if missing:
        raise ValueError("Pinned builtin overlay missing: " + ", ".join(sorted(missing)))
    return records


def copy_game(target):
    # Copy tracked game files only, not local saves, secrets, build artifacts or .git.
    files = subprocess.check_output(["git","-C",str(GAME),"ls-files","-z"]).split(b"\0")
    for raw in files:
        if not raw:
            continue
        name = os.fsdecode(raw)
        rel = Path(name)
        if rel.parts[0] in {"launcher",".github",".git"} or rel.name in {".gitignore",".gitattributes"}:
            continue
        source = GAME / rel
        if source.is_symlink() or not source.is_file():
            raise ValueError("Unsupported tracked path: " + name)
        dest = target / rel
        dest.parent.mkdir(parents=True,exist_ok=True)
        shutil.copy2(source,dest)



def digest(path):
    h=hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda:f.read(1024*1024),b""):
            h.update(chunk)
    return h.hexdigest()


def verify_engine_compatibility(engine, binary):
    version = subprocess.run([str(binary), "--version"], cwd=engine,
                             capture_output=True, text=True, timeout=30, check=True)
    first = (version.stdout + version.stderr).splitlines()
    if not first or not (first[0] == "Luanti 5.18.0" or first[0].startswith("Luanti 5.18.0 ")):
        raise ValueError("Engine binary is not Luanti 5.18.0.")
    for relative, expected in MENU_BASE_HASHES.items():
        path = engine / "builtin" / relative
        if not path.is_file() or digest(path) != expected:
            raise ValueError("Incompatible Luanti builtin: " + relative)


def copy_additional_sources(target, sources):
    records=[]
    for source in sources:
        source=Path(source).resolve()
        if not source.is_file():
            raise ValueError("Additional source archive is missing: "+str(source))
        destination=target/source.name
        if destination.exists():
            raise FileExistsError("Source archive already exists: "+str(destination))
        shutil.copy2(source,destination)
        records.append({"filename":source.name,"sha256":digest(destination)})
    return records


def build(engine, source, out, engine_version, additional_sources=()):
    if engine_version != "5.18.0":
        raise ValueError("The adapted menu requires Luanti 5.18.0.")
    engine, source, out = (p.resolve() for p in (engine,source,out))
    archive_suffix = ".zip" if os.name == "nt" else ".tar.gz"
    if out.exists() or Path(str(out)+archive_suffix).exists():
        raise FileExistsError("Output already exists; choose a fresh directory. Never overwrite a player's package.")
    if out.is_relative_to(engine) or engine.is_relative_to(out) or out == GAME:
        raise ValueError("Use separate input and output folders.")
    suffix = ".exe" if os.name=="nt" else ""
    if not (engine/"builtin").is_dir() or not any((engine/"bin"/(n+suffix)).is_file() for n in ("luanti","minetest")):
        raise ValueError("Expected an extracted run-in-place Luanti distribution with bin/ and builtin/.")
    binary = next(engine/"bin"/(n+suffix) for n in ("luanti", "minetest") if (engine/"bin"/(n+suffix)).is_file())
    verify_engine_compatibility(engine, binary)
    if not source.is_file():
        raise ValueError("Provide the exact corresponding engine source archive.")
    # Never accept an engine directory that has already been played in.
    for name in ("worlds","worldmods","mods","clientmods","screenshots","cache","minetest.conf","debug.txt"):
        p=engine/name
        if p.is_file() or (p.is_dir() and any(p.iterdir())):
            raise ValueError("Engine input contains user data: "+name+"; use a pristine engine.")
    for p in engine.rglob("*"):
        if p.is_symlink():
            raise ValueError("Engine input contains a symlink: "+str(p))
    out.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=".oak-iron-build-",dir=out.parent) as tmp:
        work=Path(tmp)
        staging=work/"package"
        staging.mkdir()
        bundled=staging/"engine"
        shutil.copytree(engine,bundled,ignore=shutil.ignore_patterns("worlds","worldmods","clientmods","screenshots","cache","debug.txt"))
        copy_menu_overlay(bundled/"builtin")
        menu_overlays=verify_staged_menu(bundled/"builtin")
        games=bundled/"games"
        if games.exists():
            shutil.rmtree(games)
        target=games/ID
        target.mkdir(parents=True)
        copy_game(target)
        # Confirm the bundled engine sees the correct game; catches non-RUN_IN_PLACE binaries.
        binary=next(bundled/"bin"/(n+suffix) for n in ("luanti","minetest") if (bundled/"bin"/(n+suffix)).is_file())
        result=subprocess.run([str(binary),"--gameid","list"],cwd=bundled,capture_output=True,text=True,timeout=30,check=True)
        if ID not in (result.stdout+"\n"+result.stderr).split():
            raise RuntimeError("Engine did not discover the bundled game. Use a RUN_IN_PLACE build.")
        subprocess.run([sys.executable,"-m","PyInstaller","--noconfirm","--clean","--onefile","--windowed",
                        "--name","OakAndIron","--distpath",str(staging),"--workpath",str(work/"build"),
                        "--specpath",str(work),str(HERE/"main.py")],cwd=work,check=True)
        notices=staging/"sources"
        notices.mkdir()
        shutil.copy2(source,notices/("luanti-"+source.name))
        additional_source_records=copy_additional_sources(notices,additional_sources)
        # Include the exact game's source, including launcher and inherited notices.
        subprocess.run(["git","-C",str(GAME),"archive","--format=zip","--output="+str(notices/"oak-and-iron-source.zip"),"HEAD"],check=True)
        shutil.copy2(HERE/"README.md",staging/"README.md")
        commit=subprocess.check_output(["git","-C",str(GAME),"rev-parse","HEAD"],text=True).strip()
        (staging/"build-info.json").write_text(json.dumps({"engine_version":engine_version,"engine_source_sha256":digest(source),"additional_sources":additional_source_records,"game_commit":commit,"menu_overlays":menu_overlays},indent=2)+"\n",encoding="utf-8")
        # Do not ship test-created logs or configuration.
        for name in ("debug.txt","minetest.conf"):
            (bundled/name).unlink(missing_ok=True)
        staging.rename(out)
    archive=shutil.make_archive(str(out),"zip" if os.name=="nt" else "gztar",root_dir=out.parent,base_dir=out.name)
    print("Portable package:",archive)
    print("SHA-256:",digest(Path(archive)))


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--engine",type=Path,required=True,help="Clean extracted run-in-place engine directory")
    parser.add_argument("--engine-source",type=Path,required=True,help="Exact corresponding Luanti source archive")
    parser.add_argument("--additional-source",type=Path,action="append",default=[],help="Additional source archive for a bundled third-party runtime; may be repeated")
    parser.add_argument("--engine-version",required=True,help="Exact engine version or commit")
    parser.add_argument("--out",type=Path,required=True,help="New output directory, outside engine input")
    args=parser.parse_args()
    if subprocess.check_output(["git","-C",str(GAME),"status","--porcelain","--untracked-files=no"],text=True).strip():
        parser.error("Commit tracked changes before packaging so source and binaries match.")
    if subprocess.check_output(["git","-C",str(GAME),"ls-files","--others","--exclude-standard","--","launcher/menu_overlay"],text=True).strip():
        parser.error("Commit the menu overlay before packaging so it is included in the source archive.")
    build(args.engine,args.engine_source,args.out,args.engine_version,args.additional_source)
