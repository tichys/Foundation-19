import fnmatch
import glob
import os
import re
import sys

PARENT_DIRECTORY = "code/**/*.dm"
BASELINE_PATH = "tools/define_sanity/baseline.txt"

EXCLUDED_FILES = [
    "code/__datastructures/*.dm",
    "code/__defines/*.dm",
    "code/_helpers/*.dm",
    "code/_global_vars/*.dm",
    "code/world.dm",
    "code/hub.dm",
    "code/modules/client/preference_setup/preference_setup.dm",
    "code/modules/tgs/**/*.dm",
    "code/modules/overmap/exoplanets/_defines/planetgen.dm",
]

DEFINE_RE = re.compile(r"^(\s+)?#define\s?([A-Z0-9_]+)\(?(.+)\)?")


def scan():
    errors = []
    for code_file in glob.glob(PARENT_DIRECTORY, recursive=True):
        path = os.path.relpath(code_file).replace("\\", "/")
        if any(fnmatch.fnmatch(path.lower(), exempt.lower()) for exempt in EXCLUDED_FILES):
            continue
        if os.path.basename(path).startswith("_"):
            continue
        with open(code_file, encoding="utf-8", errors="replace") as file:
            contents = file.read()
        for define in DEFINE_RE.finditer(contents):
            name = define.group(2)
            if not re.search(r"#undef\s+" + name, contents):
                errors.append((name, path))
    return sorted(set(errors))


def main():
    errors = scan()
    if "--update-baseline" in sys.argv:
        with open(BASELINE_PATH, "w", encoding="utf-8", newline="\n") as file:
            for name, path in errors:
                file.write(f"{name}\t{path}\n")
        print(f"Wrote {len(errors)} baseline entries.")
        return 0

    baseline = set()
    if os.path.exists(BASELINE_PATH):
        with open(BASELINE_PATH, encoding="utf-8") as file:
            for line in file:
                if "\t" in line:
                    baseline.add(tuple(line.rstrip("\n").split("\t", 1)))

    new_errors = [error for error in errors if error not in baseline]
    for name, path in new_errors:
        print(f"::error file={path},title=Define Sanity::{name} is defined locally in {path} but not undefined locally!")
    if new_errors:
        print("Please #undef the above defines or move them to code/__DEFINES.")
        return 1
    print("No unhandled local defines found.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
