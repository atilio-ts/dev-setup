#!/usr/bin/env python3
"""Finds what is installed on this machine from the git repos under the given roots
and whether the installed copy matches the repo. Read-only.

Usage: installed.py [-a] <root>...   (-a also prints installs that are up to date)
Output: STATUS<TAB>kind<TAB>repo<TAB>detail<TAB>fix
  STALE installed copy differs from the repo · OK matches · LINK symlink into the repo
  UNKNOWN the repo version can't be read (dynamic, ${...}) · SKIP the repo declares no version
  ERROR a check crashed, the rest still ran
Kinds: link (symlinked skills/agents/commands), skills-cli (npx skills), npm-global,
pip, maven (~/.m2), claude-plugin.
npm, pip, maven and plugins compare version numbers only: commits made without a version
bump are not detected. skills-cli compares files against the working tree of the repo.
"""
import filecmp
import json
import os
import re
import shutil
import subprocess
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

HOME = Path.home()
LINK_DIRS = [".claude/skills", ".claude/agents", ".claude/commands", ".agents/skills",
             ".omp/agent/skills", ".omp/agents", ".config/opencode/skills", ".config/opencode/agent"]
POM = "{http://maven.apache.org/POM/4.0.0}"
MAX_DEPTH = 4  # keep in sync with lib.sh
TREE_IGNORE = ["metadata.json", ".DS_Store", "__pycache__", ".git", "node_modules"]
out = []


def read_json(path):
    try:
        return json.loads(Path(path).read_text())
    except (OSError, ValueError):
        return None


def verdict(have, want):
    if not want:
        return "SKIP"  # the repo declares no version
    if "${" in str(want) or want == "?":
        return "UNKNOWN"
    return "OK" if have == want else "STALE"


def git(repo, *args):
    r = subprocess.run(["git", "-C", str(repo), *args], capture_output=True, text=True)
    return r.stdout.strip() if r.returncode == 0 else ""


def emit(status, kind, repo, detail, fix=""):
    out.append((status, kind, repo, detail, fix))


def find_repos(roots):
    """Same rule as list_repos in lib.sh: repos up to MAX_DEPTH below a root, nested ones included."""
    repos = {}
    for given in roots:
        given = Path(os.path.abspath(Path(given).expanduser()))  # like `cd && pwd`: no symlink resolution
        if not given.is_dir():
            sys.exit(f"not a folder: {given}")
        root = given.resolve()
        for dirpath, dirnames, _ in os.walk(root):
            depth = len(Path(dirpath).relative_to(root).parts)
            if ".git" in dirnames:
                repos[Path(dirpath)] = str(Path(given.name) / Path(dirpath).relative_to(root))
                dirnames.remove(".git")
            if depth >= MAX_DEPTH:
                dirnames.clear()
    return repos


def slug(repo):
    m = re.search(r"[:/]([^/:]+/[^/]+?)(?:\.git)?$", git(repo, "remote", "get-url", "origin"))
    return m.group(1).lower() if m else None


def safe_resolve(path):
    try:
        return path.resolve()
    except (OSError, RuntimeError):
        return None


def owner_repo(path, repos):
    if path is None:
        return None
    for repo in sorted(repos, key=lambda r: len(r.parts), reverse=True):
        if path == repo or repo in path.parents:
            return repo
    return None


def check_links(repos):
    linked = {}
    for d in LINK_DIRS:
        base = HOME / d
        if base.is_symlink():
            repo = owner_repo(safe_resolve(base), repos)
            if repo:
                linked.setdefault(repo, []).append(d)
            continue
        if not base.is_dir():
            continue
        for entry in base.iterdir():
            repo = owner_repo(safe_resolve(entry), repos) if entry.is_symlink() else None
            if repo:
                linked.setdefault(repo, []).append(d)
    for repo, dirs in linked.items():
        behind = git(repo, "rev-list", "--count", "HEAD..@{u}") or "0"
        branch = git(repo, "rev-parse", "--abbrev-ref", "HEAD")
        where = ", ".join(f"~/{d} x{dirs.count(d)}" for d in dict.fromkeys(dirs))
        detail = f"{len(dirs)} symlinks ({where}) on {branch}"
        if behind != "0":
            emit("STALE", "link", repos[repo], f"{detail}, {behind} commits behind", "pull the repo")
        else:
            emit("LINK", "link", repos[repo], detail)


def local_state(repo):
    """Warns when the repo is not on its default branch or has local changes: the compare used the working tree."""
    branch = git(repo, "rev-parse", "--abbrev-ref", "HEAD")
    default = git(repo, "symbolic-ref", "--short", "refs/remotes/origin/HEAD").removeprefix("origin/")
    notes = [f"repo on {branch}"] if default and branch != default else []
    if git(repo, "status", "--porcelain"):
        notes.append("repo has local changes")
    return f" ({', '.join(notes)}: verify before fixing)" if notes else ""


def same_tree(a, b):
    cmp = filecmp.dircmp(a, b, ignore=TREE_IGNORE)
    if cmp.left_only or cmp.right_only or cmp.diff_files or cmp.funny_files:
        return False
    return all(same_tree(a / s, b / s) for s in cmp.common_dirs)


def check_skills_cli(repos, by_slug):
    lock = HOME / ".agents/.skill-lock.json"
    if not lock.exists():
        return
    for name, s in json.loads(lock.read_text()).get("skills", {}).items():
        if not isinstance(s, dict) or not s.get("skillPath"):
            continue
        for repo in by_slug.get(str(s.get("source", "")).lower(), []):
            src = repo / Path(s["skillPath"]).parent
            dst = HOME / ".agents/skills" / name
            if src == repo:  # skill at the repo root: the rest of the repo is not part of it
                same = filecmp.cmp(dst / "SKILL.md", src / "SKILL.md", shallow=False) if (dst / "SKILL.md").exists() else False
            else:
                same = src.is_dir() and dst.is_dir() and same_tree(dst, src)
            if not src.is_dir():
                emit("STALE", "skills-cli", repos[repo], f"{name}: not in the repo{local_state(repo)}",
                     f"npx -y skills remove -g {name}")
            elif not same:
                emit("STALE", "skills-cli", repos[repo], name + local_state(repo),
                     f"npx -y skills update -g --source {s['source']}")
            else:
                emit("OK", "skills-cli", repos[repo], name)


def check_npm(repos):
    if not shutil.which("npm"):
        return
    r = subprocess.run(["npm", "root", "-g"], capture_output=True, text=True)
    if r.returncode != 0:
        return
    groot = Path(r.stdout.strip())
    for repo, name in repos.items():
        pj = repo / "package.json"
        if not pj.exists():
            continue
        pkg = read_json(pj)
        if not isinstance(pkg, dict) or not isinstance(pkg.get("name"), str):
            continue
        inst = read_json(groot / pkg["name"] / "package.json")
        if not isinstance(inst, dict):
            continue
        have, want = inst.get("version"), pkg.get("version")
        if safe_resolve(groot / pkg["name"]) == repo:
            emit("LINK", "npm-global", name, f"{pkg['name']} linked to the repo")
            continue
        st = verdict(have, want)
        emit(st, "npm-global", name, f"{pkg['name']} {have} (repo {want})",
             f"cd '{repo}' && npm ci && npm run build --if-present && npm i -g ." if st == "STALE" else "")


def check_pip(repos):
    r = subprocess.run([sys.executable, "-m", "pip", "list", "--format=json"], capture_output=True, text=True)
    if r.returncode != 0:
        return
    have = {p["name"].lower().replace("_", "-"): p["version"] for p in json.loads(r.stdout)}
    for repo, name in repos.items():
        pp = repo / "pyproject.toml"
        if not pp.exists():
            continue
        text = pp.read_text()
        m = re.search(r'^name\s*=\s*"([^"]+)"', text, re.M)
        v = re.search(r'^version\s*=\s*"([^"]+)"', text, re.M)
        if not m:
            continue
        pkg = m.group(1).lower().replace("_", "-")
        if pkg in have:
            want = v.group(1) if v else "?"
            st = verdict(have[pkg], want)
            emit(st, "pip", name, f"{pkg} {have[pkg]} (repo {want})",
                 f"{sys.executable} -m pip install -U '{repo}'" if st == "STALE" else "")


def check_maven(repos):
    m2 = HOME / ".m2/repository"
    if not m2.is_dir():
        return
    for repo, name in repos.items():
        pom = repo / "pom.xml"
        if not pom.exists():
            continue
        try:
            root = ET.parse(pom).getroot()
        except ET.ParseError:
            continue
        val = lambda k: (root.findtext(POM + k) or root.findtext(f"{POM}parent/{POM}{k}") or "").strip()
        group, art, ver = val("groupId"), root.findtext(POM + "artifactId"), val("version")
        d = m2 / group.replace(".", "/") / (art or "")
        installed = sorted(v.name for v in d.glob("*") if v.is_dir() and any(v.glob("*.jar")))
        if not installed:
            continue
        st = verdict(ver if ver in installed else installed[-1], ver)
        emit(st, "maven", name, f"{group}:{art} installed {','.join(installed)}, repo {ver}",
             f"cd '{repo}' && ./mvnw -q install -DskipTests" if st == "STALE" else "")


def check_plugins(repos, by_slug):
    known = HOME / ".claude/plugins/known_marketplaces.json"
    inst = HOME / ".claude/plugins/installed_plugins.json"
    if not known.exists() or not inst.exists():
        return
    known_data, inst_data = read_json(known) or {}, read_json(inst) or {}
    markets = {k: str((v.get("source") or {}).get("repo", "")).lower()
               for k, v in known_data.items() if isinstance(v, dict)}
    for key, entries in (inst_data.get("plugins") or {}).items():
        plugin, _, market = key.partition("@")
        for repo in by_slug.get(markets.get(market, ""), []):
            want = None
            for pj in repo.glob("**/.claude-plugin/plugin.json"):
                data = read_json(pj)
                if isinstance(data, dict) and data.get("name") == plugin:
                    want = data.get("version")
                    break
            have = entries[0].get("version") if entries else None
            st = verdict(have, want)
            emit(st, "claude-plugin", repos[repo], f"{key} {have} (repo {want})",
                 f"claude plugin marketplace update {market} && claude plugin update {key}" if st == "STALE" else "")


def main():
    args = sys.argv[1:]
    show_all = bool(args) and args[0] == "-a"
    roots = args[1:] if show_all else args
    if not roots:
        sys.exit(__doc__)
    repos = find_repos(roots)
    by_slug = {}
    for r in repos:
        if s := slug(r):
            by_slug.setdefault(s, []).append(r)
    checks = [(check_links, (repos,)), (check_skills_cli, (repos, by_slug)), (check_npm, (repos,)),
              (check_pip, (repos,)), (check_maven, (repos,)), (check_plugins, (repos, by_slug))]
    for fn, fn_args in checks:
        try:
            fn(*fn_args)
        except Exception as e:  # one broken file must not hide the other checks
            emit("ERROR", fn.__name__.removeprefix("check_"), "-", f"{type(e).__name__}: {e}"[:160])
    rows = [r for r in out if show_all or r[0] in ("STALE", "ERROR", "UNKNOWN")]
    for r in sorted(rows, key=lambda r: (r[0] != "STALE", r[2], r[1])):
        print("\t".join(r).rstrip("\t"))
    counts = {}
    for r in out:
        counts[r[0]] = counts.get(r[0], 0) + 1
    print("TOTAL\t" + " ".join(f"{k}={v}" for k, v in sorted(counts.items())) if counts else "TOTAL\tnothing installed")


if __name__ == "__main__":
    main()
