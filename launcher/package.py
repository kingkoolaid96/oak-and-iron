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
    engine, source, out = (p.resolve() for p in (engine,source,out))
    archive_suffix = ".zip" if os.name == "nt" else ".tar.gz"
    if out.exists() or Path(str(out)+archive_suffix).exists():
        raise FileExistsError("Output already exists; choose a fresh directory. Never overwrite a player's package.")
    if out.is_relative_to(engine) or engine.is_relative_to(out) or out == GAME:
        raise ValueError("Use separate input and output folders.")
    suffix = ".exe" if os.name=="nt" else ""
    if not (engine/"builtin").is_dir() or not any((engine/"bin"/(n+suffix)).is_file() for n in ("luanti","minetest")):
        raise ValueError("Expected an extracted run-in-place Luanti distribution with bin/ and builtin/.")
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
        (staging/"build-info.json").write_text(json.dumps({"engine_version":engine_version,"engine_source_sha256":digest(source),"additional_sources":additional_source_records,"game_commit":commit},indent=2)+"\n",encoding="utf-8")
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
    build(args.engine,args.engine_source,args.out,args.engine_version,args.additional_source)
