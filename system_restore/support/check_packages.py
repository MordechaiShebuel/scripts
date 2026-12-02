#!/usr/bin/env python3
import csv
import re
import subprocess
import sys

VERSION_SUFFIX = re.compile(r"-(?=\d[^ ]*_\d+$)")


def package_name(line):
    entry = line.strip()
    if not entry:
        return None
    return VERSION_SUFFIX.split(entry, maxsplit=1)[0]


def main():
    input_file = sys.argv[1] if len(sys.argv) > 1 else "void-packages.txt"
    csv_file = "availability.csv"
    install_file = "Raku_install_list.txt"
    appimage_file = "appimage_list.txt"

    try:
        result = subprocess.run(
            ["dnf", "repoquery", "--available", "--qf", "%{name}"],
            check=True,
            capture_output=True,
            text=True,
        )
    except FileNotFoundError:
        sys.exit("Could not find dnf. This script expects RakuOS to use dnf.")
    except subprocess.CalledProcessError as exc:
        sys.exit(f"dnf repoquery failed: {exc.stderr.strip()}")

    # Map lowercase names to the exact names reported by DNF.
    available = {}
    for line in result.stdout.splitlines():
        dnf_name = line.strip()
        if dnf_name:
            available.setdefault(dnf_name.lower(), dnf_name)

    install_names = []
    unavailable_names = []

    with open(input_file, encoding="utf-8") as source, \
         open(csv_file, "w", newline="", encoding="utf-8") as csv_out:
        writer = csv.writer(csv_out)
        writer.writerow(["void_entry", "package_name", "availability"])

        for line in source:
            entry = line.strip()
            name = package_name(entry)
            if not name:
                continue

            raku_name = available.get(name.lower())
            if raku_name:
                status = "available"
                install_names.append(raku_name)
            else:
                status = "unavailable"
                unavailable_names.append(name)

            writer.writerow([entry, name, status])

    with open(install_file, "w", encoding="utf-8") as out:
        out.write("\n".join(install_names))
        if install_names:
            out.write("\n")

    with open(appimage_file, "w", encoding="utf-8") as out:
        out.write("\n".join(unavailable_names))
        if unavailable_names:
            out.write("\n")

    print(f"Wrote {csv_file}, {install_file}, and {appimage_file}")


if __name__ == "__main__":
    main()
