#!/usr/bin/env python3
"""Mod and game versions for the load check (tests/load/run.sh). Standard library only.

  mods.py versions                          game versions of the stable and experimental headless builds, as a CI matrix
  mods.py optional-list --file FILE [--only NAME]
                                                optional mod names as a JSON matrix
  mods.py diff --old LOCK --new LOCK           changes between two resolved mod lists
  mods.py upgrade-tags                      latest release tag from each of the three latest minor versions, as a matrix
  mods.py resolve --info info.json --game 2.1.24 --out mods.lock [--pool DIR ...] [--extra-mod NAME ...]
                  [--released-before ISO-8601]
                  [--required-only]
                  [--optional-mod NAME ...] [--optional-mods FILE]
  mods.py fetch   --lock mods.lock --dir CACHE [--keep-unused]
                  [--png-sizes DIR --png-sizes-tools DIR]
                                                       download what CACHE lacks (needs the portal account, see below)
  mods.py key     --lock mods.lock                       hash of the resolved versions, for the cache key
  mods.py link    --lock mods.lock --dir CACHE --out MODS --razi-zip FILE|--razi-dir DIR [--extra DIR ...] [--with-extra-mods]

resolve follows the dependencies of info.json (required, "~" and "+", recursively; "?" and "!" are off) to the newest
portal release built for the game's major.minor version. A "+" dependency without such a release is left out with a
warning, as the game loads without it; a required one fails. So is a "+" dependency of another mod that is incompatible
("!") with a mod of the set: the game does not load both. With --pool the mods come from zips in those folders instead
of the portal (newest of each name), which needs no account. The lock file lists name, version and sha1 of every mod; a
cache keyed by its hash downloads nothing when no version changed.

--required-only leaves out "+" dependencies of info.json and of every mod it resolves.

--optional-mod NAME and --optional-mods FILE add optional mods and their dependencies to the load set; they are not
marked "extra". The file has one mod name per line; blank lines and lines starting with # are ignored.

--leave-out NAME excludes an optional mod; a required dependency on it fails.

--released-before ISO-8601 leaves out portal releases published after the given date. A release without a publication
date is left out with a warning. The date and publication times are compared as UTC instants. When the author deleted
every release up to that date of a required mod, its earliest later release is taken with a warning; a "+" mod is left
out as before.

--extra-mod NAME adds a mod that the game does not need (the test framework funit) and what it needs besides. The lock
marks them "extra": link leaves them out unless --with-extra-mods is given, so the load check runs without them.

--keep-unused leaves files not named in the lock in the download cache. This is useful when several locks share one
cache; without it, fetch deletes files unused by its lock.

fetch reads the account from FACTORIO_USERNAME and FACTORIO_TOKEN (the player token of that account). They never appear
in the output. It stores every downloaded zip with its images and sounds emptied (strip_media): the headless game never
reads them, and they are 96 % of the bytes, so the cache is about 0.4 GB instead of 10.
"""
import argparse
import concurrent.futures
from datetime import datetime, timezone
import glob
import hashlib
import importlib.util
import json
import os
import re
import sys
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request
import zipfile

PORTAL = "https://mods.factorio.com"
RELEASES = "https://factorio.com/api/latest-releases"
BUILTIN = {"base", "space-age", "quality", "elevated-rails", "recycler"}
# a mod name may contain spaces ("Flare Stack"): it ends at the version comparison
DEPENDENCY = re.compile(r"^\s*(!|\?|\(\?\)|~|\+)?\s*(.+?)\s*(?:(<=|>=|<|>|=)\s*([\d.]+)\s*)?$")
ZIP_NAME = re.compile(r"^(.+)_(\d+\.\d+\.\d+)\.zip$")
# Images and sounds: the headless build of the game has no graphics of its own and loads none from mods.
MEDIA = (".png", ".jpg", ".jpeg", ".webp", ".bmp", ".gif", ".dds", ".ogg", ".wav", ".mp3")
PNG_SIZES_VERSION = "png-sizes v1"
SHA1 = re.compile(r"^[0-9a-fA-F]{40}$")


def version_key(text):
    return tuple(int(part) for part in text.split("."))


def latest_minor_tags(tags, minor_count=3):
    latest = {}
    for tag in tags:
        match = re.fullmatch(r"v?(\d+)\.(\d+)\.(\d+)", tag.strip())
        if not match:
            continue
        version = tuple(int(part) for part in match.groups())
        minor = version[:2]
        if minor not in latest or version > latest[minor][0]:
            latest[minor] = (version, tag.strip())
    ordered = sorted(latest.values(), reverse=True)
    if len(ordered) < minor_count:
        fail("expected at least %d minor versions of release tags, found %d" % (minor_count, len(ordered)))
    return [tag for _, tag in ordered[:minor_count]]


def parse_iso_datetime(value):
    """Parse an ISO 8601 timestamp and normalize it to UTC."""
    if isinstance(value, datetime):
        result = value
    else:
        if value.endswith("Z"):
            value = value[:-1] + "+00:00"
        result = datetime.fromisoformat(value)
    if result.tzinfo is None:
        result = result.replace(tzinfo=timezone.utc)
    return result.astimezone(timezone.utc)


def fail(message):
    sys.stderr.write("error: " + message + "\n")
    sys.exit(1)


def get_json(url, tries=4):
    for attempt in range(tries):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "razi-load-check"}), timeout=60) as response:
                return json.load(response)
        except urllib.error.HTTPError as error:
            if error.code == 404:
                return None
            if attempt == tries - 1:
                fail("%s answered %d" % (url, error.code))
        except (urllib.error.URLError, TimeoutError, ConnectionError, json.JSONDecodeError) as error:
            if attempt == tries - 1:
                fail("cannot read %s: %s" % (url, error))
        time.sleep(2 * (attempt + 1))


def dependencies_of(info):
    for dependency in info.get("dependencies", []):
        match = DEPENDENCY.match(dependency)
        if match:
            yield match.groups()


def game_accepts(dependencies, game):
    """False when a release asks for a newer (or other) base than the game."""
    for prefix, name, operator, wanted in dependencies:
        if name != "base" or prefix in ("?", "(?)", "!") or not operator:
            continue
        have, want = version_key(game), version_key(wanted)
        want = want + (0,) * (3 - len(want))
        if (operator == ">=" and have < want) or (operator == ">" and have <= want) or (operator == "=" and have[:len(want)] != want):
            return False
    return True


def cmd_versions(args):
    data = get_json(RELEASES)
    builds = {}
    for channel in ("stable", "experimental"):
        version = data.get(channel, {}).get("headless")
        if not version:
            fail("no headless build for %s in %s" % (channel, RELEASES))
        builds.setdefault(version, []).append(channel)
    include = [{"version": version, "channels": " and ".join(channels)} for version, channels in sorted(builds.items())]
    print("matrix=" + json.dumps({"include": include}, separators=(",", ":")))
    print("stable=" + data["stable"]["headless"])
    return 0


def cmd_optional_list(args):
    with open(args.file) as file:
        names = [line.strip() for line in file if line.strip() and not line.lstrip().startswith("#")]
    if args.only:
        if args.only not in names:
            fail("optional mod is not in %s: %s" % (args.file, args.only))
        names = [args.only]
    print("matrix=" + json.dumps(names, separators=(",", ":")))
    return 0


def cmd_diff(args):
    old = {entry["name"]: entry["version"] for entry in read_lock(args.old)["mods"]}
    new = {entry["name"]: entry["version"] for entry in read_lock(args.new)["mods"]}
    changes = []
    for name in sorted(old.keys() | new.keys()):
        if name not in old:
            changes.append((name, "added %s %s" % (name, new[name])))
        elif name not in new:
            changes.append((name, "removed %s %s" % (name, old[name])))
        elif old[name] != new[name]:
            changes.append((name, "updated %s %s -> %s" % (name, old[name], new[name])))
    if changes:
        print("\n".join(line for _, line in sorted(changes)))
    else:
        print("no changes")
    return 0


def cmd_upgrade_tags(args):
    tags = sys.stdin.read().splitlines()
    selected = latest_minor_tags(tags)
    print("matrix=" + json.dumps({"from": selected + ["former", "former-kept"]}, separators=(",", ":")))
    return 0


def zip_info(path):
    with zipfile.ZipFile(path) as archive:
        name = next(entry for entry in archive.namelist() if entry.count("/") == 1 and entry.endswith("/info.json"))
        return json.loads(archive.read(name))


def sha1_of(path):
    digest = hashlib.sha1()
    with open(path, "rb") as file:
        for block in iter(lambda: file.read(1 << 20), b""):
            digest.update(block)
    return digest.hexdigest()


class Portal:
    def __init__(self, game, released_before=None):
        self.game = game
        self.minor = ".".join(game.split(".")[:2])
        self.released_before = parse_iso_datetime(released_before) if released_before else None
        self.cache = {}
        self.later_allowed = set()

    @staticmethod
    def entry(name, release):
        return None if release is None else {
            "name": name, "version": release["version"], "file_name": release["file_name"], "sha1": release["sha1"],
            "download_url": release["download_url"], "dependencies": release.get("info_json", {}).get("dependencies", []),
        }

    def releases(self, name):
        """The newest release up to the date, and the oldest one after it."""
        if name not in self.cache:
            data = get_json("%s/api/mods/%s/full" % (PORTAL, urllib.parse.quote(name)))
            best, oldest_later, oldest_later_key = None, None, None
            for release in (data or {}).get("releases", []):
                info = release.get("info_json", {})
                if info.get("factorio_version") != self.minor or not game_accepts(list(dependencies_of(info)), self.game):
                    continue
                if self.released_before is not None:
                    released_at = release.get("released_at")
                    if not released_at:
                        sys.stderr.write("warning: %s %s has no released_at, left out\n" % (name, release["version"]))
                        continue
                    try:
                        release_date = parse_iso_datetime(released_at)
                    except (TypeError, ValueError):
                        sys.stderr.write("warning: %s %s has an invalid released_at, left out\n" % (name, release["version"]))
                        continue
                    if release_date > self.released_before:
                        key = (release_date, version_key(release["version"]))
                        if oldest_later_key is None or key < oldest_later_key:
                            oldest_later, oldest_later_key = release, key
                        continue
                if best is None or version_key(release["version"]) > version_key(best["version"]):
                    best = release
            self.cache[name] = (self.entry(name, best), self.entry(name, oldest_later))
        return self.cache[name]

    def newest(self, name):
        best, later = self.releases(name)
        if best is None and name in self.later_allowed:
            return later
        return best

    def allow_later(self, name):
        """For a required mod whose releases up to the date were all deleted: take the oldest later one instead."""
        best, later = self.releases(name)
        if best is not None or later is None or name in self.later_allowed:
            return False
        self.later_allowed.add(name)
        return True

    def report_later(self, chosen):
        for name in sorted(self.later_allowed & set(chosen)):
            sys.stderr.write("warning: %s has no release up to %s on the portal any more, took the oldest later one, %s\n"
                             % (name, self.released_before.isoformat(), chosen[name]["version"]))


class Pool:
    def __init__(self, folders):
        self.mods = {}
        for folder in folders:
            for path in glob.glob(os.path.join(folder, "*.zip")):
                if os.path.islink(path):
                    print("skipped symlink", path, file=sys.stderr)
                    continue
                match = ZIP_NAME.match(os.path.basename(path))
                if not match:
                    continue
                name, version = match.groups()
                if name not in self.mods or version_key(version) > version_key(self.mods[name]["version"]):
                    self.mods[name] = {"name": name, "version": version, "file_name": os.path.basename(path), "path": os.path.abspath(path)}

    later_allowed = set()

    @staticmethod
    def allow_later(name):
        return False

    @staticmethod
    def report_later(chosen):
        pass

    def newest(self, name):
        mod = self.mods.get(name)
        if mod is not None and "dependencies" not in mod:
            mod["dependencies"] = zip_info(mod["path"]).get("dependencies", [])
        return mod


def cmd_resolve(args):
    with open(args.info) as file:
        info = json.load(file)
    source = Pool(args.pool) if args.pool else Portal(args.game, args.released_before)
    optional = set(args.optional_mod or [])
    if args.optional_mods:
        with open(args.optional_mods) as file:
            for line in file:
                name = line.strip()
                if name and not name.startswith("#"):
                    optional.add(name)
    leave_out = set(args.leave_out or [])
    unknown_leave_out = leave_out - optional
    if unknown_leave_out:
        fail("cannot leave out names that are not in the optional set: %s" % ", ".join(sorted(unknown_leave_out)))
    optional.difference_update(leave_out)
    asked = {name for name in optional if name not in BUILTIN}
    # A "+" dependency is optional to the game ("optional but recommended"), so one without a release for the game
    # is left out with a warning; a missing mod fails only when something requires it.
    roots, hard_roots, root_required = set(asked), set(), set()
    for prefix, name, _, _ in dependencies_of(info):
        if prefix in ("!", "?", "(?)") or name in BUILTIN or (args.required_only and prefix == "+"):
            continue
        if name in leave_out:
            if prefix == "+":
                continue
            fail("cannot leave out required dependency %s of %s" % (name, info.get("name", "<root>")))
        roots.add(name)
        hard_roots.add(name)
        if prefix != "+" and name not in asked:
            root_required.add(name)

    def closure(excluded):
        chosen, missing = {}, set()
        # Being explicitly asked requires a release, but does not make a mod hard by itself.
        required = set(root_required) | set(asked)
        hard = set(hard_roots) | set(root_required)

        def walk(wave):
            while wave:
                # one wave at a time so the portal can be asked in parallel
                with concurrent.futures.ThreadPoolExecutor(max_workers=8) as pool:
                    found = dict(zip(sorted(wave), pool.map(source.newest, sorted(wave))))
                wave = set()
                for name, release in found.items():
                    if release is None:
                        missing.add(name)
                        continue
                    chosen[name] = release
                    for prefix, dependency, _, _ in dependencies_of({"dependencies": release["dependencies"]}):
                        if prefix in ("!", "?", "(?)") or dependency in BUILTIN or (args.required_only and prefix == "+"):
                            continue
                        if dependency in leave_out:
                            if prefix == "+":
                                continue
                            fail("cannot leave out required dependency %s of %s" % (dependency, name))
                        if prefix != "+":
                            required.add(dependency)
                            hard.add(dependency)
                        elif dependency in excluded:
                            continue
                        if dependency not in chosen and dependency not in missing:
                            wave.add(dependency)

        walk(set(roots))
        needed = set(chosen)
        extra = {name for name in args.extra_mod or [] if name not in chosen}
        required.update(extra)
        hard.update(extra)
        walk(extra)
        return chosen, missing, required, hard, needed

    def conflict(chosen, required, hard):
        """A recommended mod of another mod that cannot be loaded with the rest, and the mod it conflicts with."""
        # Mods the root declares incompatible come first: leaving one out may also settle its other conflicts.
        pairs = [(name, info["name"]) for prefix, name, _, _ in dependencies_of(info) if prefix == "!" and name in chosen]
        pairs += [(name, other) for name in sorted(chosen)
                  for prefix, other, _, _ in dependencies_of({"dependencies": chosen[name]["dependencies"]})
                  if prefix == "!" and other in chosen]
        for declaring, other in pairs:
            if declaring in hard or other in hard:
                fail("incompatible mods in required closure: %s and %s" % (declaring, other))
            for name, against in ((declaring, other), (other, declaring)):
                if name in chosen and name not in roots and name not in asked and name not in required:
                    return name, against
        return None

    excluded = {}
    while True:
        chosen, missing, required, hard, needed = closure(excluded)
        # every listed allow_later must run: no short-circuit
        if [name for name in sorted(missing & required) if source.allow_later(name)]:
            continue
        found = conflict(chosen, required, hard)
        if found is None:
            break
        excluded[found[0]] = found[1]
        # the excluded mod may have been the one that required a fallback: decide them again for the smaller set
        source.later_allowed.clear()
    source.report_later(chosen)
    for name in chosen:
        if name not in needed:
            chosen[name]["extra"] = True
    for name in sorted(excluded):
        sys.stderr.write("warning: the recommended %s is incompatible with %s, left out\n" % (name, excluded[name]))
    if missing & required:
        fail("no release for game %s of: %s" % (args.game, ", ".join(sorted(missing & required))))
    for name in sorted(missing):
        sys.stderr.write("warning: no release for game %s of the recommended %s, left out\n" % (args.game, name))
    still_resolved = leave_out & chosen.keys()
    if still_resolved:
        fail("mods requested with --leave-out remain resolved: %s" % ", ".join(sorted(still_resolved)))
    mods = [{key: value for key, value in chosen[name].items() if key != "dependencies"} for name in sorted(chosen)]
    os.makedirs(os.path.dirname(args.out) or ".", exist_ok=True)
    with open(args.out, "w") as file:
        json.dump({"game": args.game, "mods": mods}, file, indent=1)
        file.write("\n")
    print("%d mods for Factorio %s" % (len(mods), args.game))
    return 0


def read_lock(path):
    with open(path) as file:
        return json.load(file)


def strip_media(path):
    """Rewrite the zip at path with every image and sound emptied. The files stay, so every path a prototype names
    still exists."""
    slim = path + ".slim"
    try:
        with zipfile.ZipFile(path) as source, zipfile.ZipFile(slim, "w", zipfile.ZIP_DEFLATED) as target:
            for info in source.infolist():
                data = b"" if info.filename.lower().endswith(MEDIA) else source.read(info)
                target.writestr(info, data, compress_type=zipfile.ZIP_DEFLATED)
    except Exception:
        if os.path.exists(slim):
            os.remove(slim)
        raise
    os.replace(slim, path)


def load_png_sizes_tools(directory):
    path = os.path.join(directory, "png_sizes.py")
    if not os.path.isfile(path):
        fail("no PNG size indexer at %s" % path)
    sys.dont_write_bytecode = True
    spec = importlib.util.spec_from_file_location("razi_load_png_sizes", path)
    if spec is None or spec.loader is None:
        fail("cannot load PNG size indexer at %s" % path)
    module = importlib.util.module_from_spec(spec)
    try:
        spec.loader.exec_module(module)
    except Exception as error:
        fail("cannot load PNG size indexer (%s)" % type(error).__name__)
    if not callable(getattr(module, "index_zip", None)):
        fail("PNG size indexer has no index_zip function: %s" % path)
    return module


def has_png_size_index(path, sha1):
    try:
        with open(path, "rb") as file:
            contents = file.read()
        with open(path + ".sha256", encoding="ascii") as file:
            expected_digest = file.read().strip()
        header = contents.splitlines()[0].decode("utf-8")
    except (OSError, UnicodeError, IndexError):
        return False
    return (header == "# %s sha1=%s" % (PNG_SIZES_VERSION, sha1)
            and expected_digest == hashlib.sha256(contents).hexdigest())


def write_png_size_index(path, archive_path, sha1, png_sizes):
    sizes = png_sizes.index_zip(archive_path)
    directory = os.path.dirname(path) or "."
    fd, temporary = tempfile.mkstemp(prefix=os.path.basename(path) + ".", suffix=".tmp", dir=directory)
    try:
        with os.fdopen(fd, "w", encoding="utf-8", newline="\n") as file:
            file.write("# %s sha1=%s\n" % (PNG_SIZES_VERSION, sha1))
            for name, (width, height) in sorted(sizes.items()):
                file.write("%s\t%d\t%d\n" % (name, width, height))
        with open(temporary, "rb") as file:
            digest = hashlib.sha256(file.read()).hexdigest()
        checksum_path = path + ".sha256"
        checksum_fd, checksum_temporary = tempfile.mkstemp(
            prefix=os.path.basename(checksum_path) + ".", suffix=".tmp", dir=directory)
        with os.fdopen(checksum_fd, "w", encoding="ascii", newline="\n") as file:
            file.write(digest + "\n")
    except Exception:
        for candidate in (temporary, locals().get("checksum_temporary")):
            if candidate and os.path.exists(candidate):
                os.remove(candidate)
        raise
    return temporary, checksum_temporary


def download(entry, target, username, token, png_sizes=None):
    query = urllib.parse.urlencode({"username": username, "token": token})
    url = PORTAL + entry["download_url"] + "?" + query
    last = "unknown"
    for attempt in range(4):
        index_temporary = None
        checksum_temporary = None
        try:
            with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "razi-load-check"}), timeout=120) as response:
                with open(target + ".part", "wb") as file:
                    while True:
                        block = response.read(1 << 20)
                        if not block:
                            break
                        file.write(block)
            if entry.get("sha1") and sha1_of(target + ".part") != entry["sha1"]:
                last = "sha1 does not match"
                continue
            if png_sizes:
                module, index_path, sha1 = png_sizes
                index_temporary, checksum_temporary = write_png_size_index(index_path, target + ".part", sha1, module)
            try:
                strip_media(target + ".part")
            except zipfile.BadZipFile:
                last = "not a zip"
                continue
            os.replace(target + ".part", target)
            if index_temporary:
                os.replace(index_temporary, index_path)
                index_temporary = None
                os.replace(checksum_temporary, index_path + ".sha256")
                checksum_temporary = None
            return None
        except urllib.error.HTTPError as error:
            last = "the portal answered %d" % error.code
            if error.code in (401, 403):
                break  # the account or token is wrong: retrying does not help
        except (urllib.error.URLError, TimeoutError, ConnectionError) as error:
            last = type(error).__name__
        except (OSError, RuntimeError, ValueError, KeyError, zipfile.BadZipFile) as error:
            last = "could not index PNG sizes: %s" % type(error).__name__
            break
        finally:
            for temporary in (index_temporary, checksum_temporary):
                if temporary and os.path.exists(temporary):
                    os.remove(temporary)
        time.sleep(3 * (attempt + 1))
    if os.path.exists(target + ".part"):
        os.remove(target + ".part")
    return last


def cmd_fetch(args):
    lock = read_lock(args.lock)
    os.makedirs(args.dir, exist_ok=True)
    wanted = {entry["file_name"] for entry in lock["mods"]}
    if not args.keep_unused:
        for path in glob.glob(os.path.join(args.dir, "*")):
            if os.path.basename(path) not in wanted:
                os.remove(path)  # a version that is not in use any more: keeps the cache from growing
    remote_mods = [entry for entry in lock["mods"] if not entry.get("path")]
    todo = [entry for entry in remote_mods
            if not os.path.exists(os.path.join(args.dir, entry["file_name"]))]
    print("%d of %d mods in the cache, %d to download" % (len(remote_mods) - len(todo), len(remote_mods), len(todo)))

    png_sizes_dir = getattr(args, "png_sizes", None)
    png_indexer = None
    png_indexes = {}
    png_cached = 0
    if png_sizes_dir:
        tools_dir = getattr(args, "png_sizes_tools", None)
        if not tools_dir:
            fail("--png-sizes-tools is required with --png-sizes")
        png_indexer = load_png_sizes_tools(tools_dir)
        os.makedirs(png_sizes_dir, exist_ok=True)
        for entry in lock["mods"]:
            if entry.get("path"):
                continue  # pool mods keep their original PNGs and need no index
            sha1 = entry.get("sha1", "")
            if not SHA1.fullmatch(sha1):
                fail("%s has no valid sha1 in mods.lock; cannot index PNG sizes" % entry["name"])
            sha1 = sha1.lower()
            index_path = os.path.join(png_sizes_dir, sha1 + ".tsv")
            if has_png_size_index(index_path, sha1):
                png_cached += 1
            else:
                png_indexes[entry["file_name"]] = (png_indexer, index_path, sha1)

    if not todo and not png_indexes:
        if png_sizes_dir:
            print("png sizes: 0 indexed, %d from cache" % png_cached)
        return 0
    username, token = os.environ.get("FACTORIO_USERNAME", ""), os.environ.get("FACTORIO_TOKEN", "")
    if not username:
        fail("FACTORIO_USERNAME is empty. Set the repository variable FACTORIO_USERNAME to the name of the Factorio account "
             "whose player token is in the secret FACTORIO_PLAYER_TOKEN (the service-username next to the token in "
             "player-data.json).")
    if not token:
        fail("FACTORIO_TOKEN is empty (the repository secret FACTORIO_PLAYER_TOKEN; a pull request from a fork gets no secrets)")
    # a cheap request that only needs a valid account and token: a wrong pair fails here with an explanation, not in 183 downloads
    try:
        urllib.request.urlopen(urllib.request.Request(PORTAL + "/api/bookmarks?" + urllib.parse.urlencode({"username": username, "token": token}),
                                                      headers={"User-Agent": "razi-load-check"}), timeout=60).close()
    except urllib.error.HTTPError as error:
        if error.code in (401, 403):
            fail("the mod portal does not accept FACTORIO_USERNAME with FACTORIO_TOKEN (answer %d). The username must be the name "
                 "of the Factorio account the player token belongs to (service-username beside service-token in player-data.json); "
                 "the token must be the player token, not the portal API key used for releases." % error.code)
        fail("the mod portal answered %d to the account check" % error.code)
    except (urllib.error.URLError, TimeoutError, ConnectionError) as error:
        fail("cannot reach the mod portal: " + type(error).__name__)
    def run_download(entry, target, png_sizes):
        try:
            return download(entry, target, username, token, png_sizes)
        except Exception as error:
            if os.path.exists(target + ".part"):
                os.remove(target + ".part")
            return "download failed: %s" % type(error).__name__

    download_tasks = [
        (entry, os.path.join(args.dir, entry["file_name"]), png_indexes.get(entry["file_name"]))
        for entry in todo
    ]
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
        results = list(pool.map(lambda task: run_download(*task), download_tasks))
    failed = [(task[0]["name"], reason) for task, reason in zip(download_tasks, results) if reason]
    for name, reason in failed:
        sys.stderr.write("error: %s: %s\n" % (name, reason))
    if failed:
        if any("401" in reason or "403" in reason for _, reason in failed):
            sys.stderr.write("The portal refused the account. FACTORIO_USERNAME must be the account whose token this is, "
                             "and the token must be that account's player token.\n")
        return 1

    index_only = [entry for entry in lock["mods"]
                  if entry["file_name"] in png_indexes and entry not in todo]
    temporary_archives = []
    index_tasks = []
    for entry in index_only:
        fd, target = tempfile.mkstemp(prefix=".png-index-", suffix=".zip", dir=args.dir)
        os.close(fd)
        os.remove(target)
        temporary_archives.append(target)
        index_tasks.append((entry, target, png_indexes[entry["file_name"]]))
    try:
        with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
            index_results = list(pool.map(lambda task: run_download(*task), index_tasks))
    finally:
        for target in temporary_archives:
            for path in (target, target + ".part"):
                if os.path.exists(path):
                    os.remove(path)
    index_failed = [(task[0]["name"], reason) for task, reason in zip(index_tasks, index_results) if reason]
    for name, reason in index_failed:
        sys.stderr.write("error: %s: %s\n" % (name, reason))
    if index_failed:
        return 1

    print("downloaded %d mods, %.0f MB in the cache" % (len(todo), sum(os.path.getsize(os.path.join(args.dir, e["file_name"])) for e in remote_mods) / 1e6))
    if png_sizes_dir:
        print("png sizes: %d indexed, %d from cache" % (len(png_indexes), png_cached))
    return 0


def cmd_key(args):
    # the same mods give the same key whatever the game version they were resolved for
    lines = ["%s %s %s" % (entry["name"], entry["version"], entry.get("sha1", "")) for entry in read_lock(args.lock)["mods"]]
    print(hashlib.sha256("\n".join(sorted(lines)).encode()).hexdigest()[:20])
    return 0


def cmd_link(args):
    lock = read_lock(args.lock)
    os.makedirs(args.out, exist_ok=True)
    for path in glob.glob(os.path.join(args.out, "*")):
        if os.path.islink(path) or os.path.isfile(path):
            os.remove(path)
    names = []
    for entry in lock["mods"]:
        if entry.get("extra") and not args.with_extra_mods:
            continue
        source = entry.get("path") or os.path.join(args.dir, entry["file_name"])
        if not os.path.exists(source):
            fail("%s is missing; run fetch first" % source)
        os.symlink(os.path.abspath(source), os.path.join(args.out, entry["file_name"]))
        names.append(entry["name"])
    if args.razi_zip:
        os.symlink(os.path.abspath(args.razi_zip), os.path.join(args.out, os.path.basename(args.razi_zip)))
    else:
        os.symlink(os.path.abspath(args.razi_dir), os.path.join(args.out, "razi-protocol"))
    for extra in args.extra or []:
        with open(os.path.join(extra, "info.json")) as file:
            extra_name = json.load(file)["name"]
        os.symlink(os.path.abspath(extra), os.path.join(args.out, extra_name))
        names.append(extra_name)
    mods = [{"name": name, "enabled": True} for name in ["base", "space-age", "quality", "elevated-rails", "recycler", "razi-protocol"] + sorted(names)]
    with open(os.path.join(args.out, "mod-list.json"), "w") as file:
        json.dump({"mods": mods}, file, indent=1)
    print("mod-list.json: razi-protocol and %d mods" % len(names))
    return 0


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("versions").set_defaults(run=cmd_versions)
    optional_list = sub.add_parser("optional-list")
    optional_list.add_argument("--file", required=True)
    optional_list.add_argument("--only")
    optional_list.set_defaults(run=cmd_optional_list)
    diff = sub.add_parser("diff")
    diff.add_argument("--old", required=True)
    diff.add_argument("--new", required=True)
    diff.set_defaults(run=cmd_diff)
    upgrade_tags = sub.add_parser("upgrade-tags")
    upgrade_tags.set_defaults(run=cmd_upgrade_tags)
    resolve = sub.add_parser("resolve")
    resolve.add_argument("--info", required=True)
    resolve.add_argument("--game", required=True)
    resolve.add_argument("--out", required=True)
    resolve.add_argument("--pool", action="append")
    resolve.add_argument("--released-before", type=parse_iso_datetime)
    resolve.add_argument("--extra-mod", action="append")
    resolve.add_argument("--optional-mod", action="append")
    resolve.add_argument("--optional-mods")
    resolve.add_argument("--leave-out", action="append")
    resolve.add_argument("--required-only", action="store_true")
    resolve.set_defaults(run=cmd_resolve)
    fetch = sub.add_parser("fetch")
    fetch.add_argument("--lock", required=True)
    fetch.add_argument("--dir", required=True)
    fetch.add_argument("--keep-unused", action="store_true")
    fetch.add_argument("--png-sizes")
    fetch.add_argument("--png-sizes-tools")
    fetch.set_defaults(run=cmd_fetch)
    key = sub.add_parser("key")
    key.add_argument("--lock", required=True)
    key.set_defaults(run=cmd_key)
    link = sub.add_parser("link")
    link.add_argument("--lock", required=True)
    link.add_argument("--dir")
    link.add_argument("--out", required=True)
    link.add_argument("--razi-zip")
    link.add_argument("--razi-dir")
    link.add_argument("--extra", action="append")
    link.add_argument("--with-extra-mods", action="store_true")
    link.set_defaults(run=cmd_link)
    args = parser.parse_args()
    sys.exit(args.run(args))


if __name__ == "__main__":
    main()
