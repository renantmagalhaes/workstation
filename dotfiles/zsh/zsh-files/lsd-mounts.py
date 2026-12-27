"""Mark Linux mount points in interactive lsd output without changing column widths."""

import errno
import fcntl
import os
import re
import subprocess
import sys
import termios
from urllib.parse import unquote_to_bytes


def mount_points():
    # Mountinfo includes bind mounts. Its fifth field escapes spaces, tabs,
    # newlines and backslashes as octal sequences.
    with open("/proc/self/mountinfo", "rb") as table:
        return {
            re.sub(rb"\\([0-7]{3})", lambda m: bytes([int(m[1], 8)]), row.split()[4])
            for row in table
        }


# Use lsd's file URLs for exact paths, even in grids, trees and quoted names.
# Match only the active directory style, leaving symlinks to mounts alone.
directory = re.search(r"(?:^|:)di=01;(38;2;\d+;\d+;\d+)(?:$|:)", os.getenv("LS_COLORS", ""))
DIR_COLOR = b"\033[" + (directory[1].encode() if directory else b"38;2;181;153;255") + b"m"
MOUNT_BG = b"\033[48;2;59;48;96m"  # Deep indigo (#3B3060)
RESET_BG = b"\033[49m"
DRIVE = "\033[38;2;213;255;87m ".encode() + DIR_COLOR
LINK = re.compile(
    rb"(?:(?P<dir>" + re.escape(DIR_COLOR) + rb"\033\[1m)(?P<icon>[^\033]*))?"
    rb"\033\]8;;file://(?P<url>[^\033]*)\033\\(?P<name>[^\033]*)\033\]8;;\033\\"
)


def decorate(match, mounts):
    name = match["name"]
    if not match["dir"]:
        return name
    icon = match["icon"]
    if name not in (b".", b"..") and unquote_to_bytes(match["url"]) in mounts:
        # End the highlight before grid padding or the next column.
        return match["dir"] + MOUNT_BG + (DRIVE if icon else b"") + name + RESET_BG
    return match["dir"] + icon + name


def main():
    args = ["lsd", *sys.argv[1:]]
    try:
        mounts = mount_points()
        # A regular pipe makes lsd disable icons and collapse its grid to one
        # column. Give it a terminal with the real terminal's dimensions.
        master, slave = os.openpty()
        size = fcntl.ioctl(1, termios.TIOCGWINSZ, bytes(8))
        fcntl.ioctl(slave, termios.TIOCSWINSZ, size)
    except OSError:
        os.execvp("lsd", args)

    with subprocess.Popen(["lsd", "--hyperlink=always", *args[1:]], stdout=slave) as proc:
        os.close(slave)
        with os.fdopen(master, "rb") as stream:
            try:
                for line in stream:
                    line = line.removesuffix(b"\r\n")
                    print_line = LINK.sub(lambda m: decorate(m, mounts), line)
                    sys.stdout.buffer.write(print_line + b"\n")
            except OSError as exc:
                if exc.errno != errno.EIO:  # Linux PTY EOF
                    raise
    return proc.returncode


if __name__ == "__main__":
    sys.exit(main())
