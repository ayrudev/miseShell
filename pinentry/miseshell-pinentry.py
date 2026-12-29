# gpg-agent starts this with miseshell-pinentry when it needs a pin. miseShell shows the
# window, this only passes things on. when the shell can't, it's the gnome one like before
# with --watch-touch it tells the shell when the yubikey is waiting for a touch
import ctypes, json, os, pathlib, re, select, signal, socket, subprocess, sys, time
from urllib.parse import unquote

FALLBACK = "pinentry-gnome3"

# what gpg-agent expects, see libgpg-error
CANCELED = "ERR 83886179 Operation cancelled <Pinentry>"
NOT_CONFIRMED = "ERR 83886194 Not confirmed <Pinentry>"

TEXTS = {
    "SETTITLE": "title", "SETDESC": "description", "SETPROMPT": "prompt", "SETERROR": "error",
    "SETOK": "ok", "SETCANCEL": "cancel", "SETNOTOK": "notOk",
    "SETREPEAT": "repeat", "SETREPEATERROR": "repeatError",
}


def connect():
    try:
        shell = socket.socket(socket.AF_UNIX)
        shell.settimeout(1) # in case it's stuck
        shell.connect(os.environ["XDG_RUNTIME_DIR"] + "/miseshell-pinentry.sock")
        lines = shell.makefile("rw", encoding="utf-8")

        # it says "busy" while the screen is locked
        if lines.readline() == "ready\n":
            shell.settimeout(None)
            return lines
    except (OSError, KeyError):
        pass

    os.execvp(FALLBACK, [FALLBACK, *sys.argv[1:]])


def ask(shell, kind, texts):
    try:
        shell.write(json.dumps({"type": kind, **texts}) + "\n")
        shell.flush()
        return json.loads(shell.readline())
    except (OSError, ValueError): # the shell was closed
        return {"answer": "cancel"}


def reply(*lines):
    print(*lines, sep="\n", flush=True)


# what the pin is for, in plain words. gpg-agent only says which program asked
def arguments(pid):
    with open(f"/proc/{pid}/cmdline", encoding="utf-8", errors="replace") as file:
        return file.read().split("\0")[:-1]


def status(pid):
    with open(f"/proc/{pid}/stat", encoding="utf-8", errors="replace") as file:
        return file.read().rpartition(")")[2].split() # the name before it can have spaces


def parent(pid):
    return int(status(pid)[1])


def started(pid):
    return int(status(pid)[19])


# "commit" from: git -C folder -c name=value commit -m text
def git_command(args):
    args = iter(args[1:])

    for arg in args:
        if arg in ("-C", "-c", "--git-dir", "--work-tree"):
            next(args, None)
        elif not arg.startswith("-"):
            return arg

    return ""


def repo_name(url):
    return re.sub(r"\.git/?$", "", url.strip("'\" /")).replace(":", "/").split("/")[-1]


# as it's called online, or the folder's name
def repo_of(pid):
    folder = pathlib.Path(os.readlink(f"/proc/{pid}/cwd"))

    for path in (folder, *folder.parents):
        if (path / ".git").exists():
            try:
                url = re.search(r"^\s*url\s*=\s*(.+)$", (path / ".git/config").read_text(), re.M)
                return repo_name(url[1]) if url else path.name
            except OSError: # .git is a file in worktrees
                return path.name

    return folder.name


def reason(pid):
    args = arguments(pid)
    name = os.path.basename(args[0])
    git = None # the first one, "rebase" and not the "commit" it starts
    ancestor = parent(pid)

    while ancestor > 1:
        ancestor_args = arguments(ancestor)

        if ancestor_args and os.path.basename(ancestor_args[0]) == "git":
            git = (ancestor, git_command(ancestor_args))

        ancestor = parent(ancestor)

    if name == "ssh":
        # ssh [options] git@github.com git-receive-pack 'user/repo.git'
        for index, arg in enumerate(args):
            if match := re.match(r"git-(receive|upload)-pack\b\s*(.*)", arg):
                repo = repo_name(match[2] or args[index + 1])
                host = args[index - 1].split("@")[-1]
                return f"Push {repo} to {host}" if match[1] == "receive" else f"Get {repo} from {host}"

        # the host is the first one that isn't an option or its value
        rest = iter(args[1:])

        for arg in rest:
            if re.fullmatch(r"-[BbcDEeFIiJLlmOoPpRSWw]", arg):
                next(rest, None)
            elif not arg.startswith("-"):
                return f"Connect to {arg.split('@')[-1]}"

    if name in ("gpg", "gpg2"):
        if git:
            what = {"tag": "a tag", "rebase": "commits", "push": "a push"}.get(git[1], "a commit")
            return f"Sign {what} in {repo_of(git[0])}"

        short = "".join(arg[1:] for arg in args if re.fullmatch(r"-[a-z]+", arg))
        long = {arg[2:] for arg in args if arg.startswith("--")}

        if "d" in short or long & {"decrypt", "decrypt-files"}:
            return "Decrypt a file"

        if set("sb") & set(short) or long & {"sign", "detach-sign", "clearsign", "clear-sign"}:
            return "Sign a file"

        if long & {"card-edit", "edit-card", "change-pin"}:
            return "Change the card"

        if long & {"edit-key", "quick-gen-key", "quick-generate-key", "full-gen-key", "full-generate-key", "gen-key", "generate-key", "quick-add-key"}:
            return "Change a key"

    return f"Asked by {name}"


# the program that needs the key now, or at least the last one that was started
def newest_reason():
    found = []

    for pid in filter(str.isdigit, os.listdir("/proc")):
        try:
            if os.path.basename(arguments(pid)[0]) in ("gpg", "gpg2", "ssh", "ssh-keygen"):
                found.append((started(pid), int(pid)))
        except (OSError, IndexError): # it's gone, or has no arguments
            pass

    try:
        return reason(max(found)[1])
    except (OSError, ValueError, IndexError):
        return ""


# the key never says that it's waiting. but it does one thing at a time, so if even a
# simple question gets no answer, it's busy with a signature
def wait_while_busy(agent_socket):
    with socket.socket(socket.AF_UNIX) as agent:
        agent.connect(agent_socket)
        buffer = b""
        busy = False

        def read_line():
            nonlocal buffer, busy

            while b"\n" not in buffer:
                if not busy and not select.select([agent], [], [], 0.2)[0]:
                    busy = True
                    print(json.dumps({"waiting": True, "reason": newest_reason()}), flush=True)

                data = agent.recv(4096)

                if not data:
                    return b"ERR"

                buffer += data

            line, _, buffer = buffer.partition(b"\n")
            return line

        def ask(question):
            agent.sendall(question + b"\n")

            while not (line := read_line()).startswith((b"OK", b"ERR")):
                pass

            return line.startswith(b"OK")

        read_line() # hello

        # it would start scdaemon otherwise, and nobody else could use the key
        if ask(b"GETINFO scd_running"):
            ask(b"SCD SERIALNO")

        if busy:
            print(json.dumps({"waiting": False}), flush=True)

        return busy


def watch_touch():
    home = pathlib.Path(os.environ.get("GNUPGHOME", "~/.gnupg")).expanduser()
    keys = home / "private-keys-v1.d"

    # "shadowed" ones are on a card
    if not any("shadowed-private-key" in key.read_text(errors="replace") for key in keys.glob("*.key")):
        return

    agent_socket = subprocess.run(["gpgconf", "--list-dirs", "agent-socket"], capture_output=True, text=True).stdout.strip()
    libc = ctypes.CDLL(None)
    IN_OPEN = 0x20
    opened = libc.inotify_init()
    libc.inotify_add_watch(opened, os.fsencode(keys), IN_OPEN)
    until = 0

    # gpg-agent opens the key's file before it uses the key, the rest comes a bit later
    while True:
        ready = select.select([opened, sys.stdin], [], [], 0.3 if time.monotonic() < until else None)[0]

        if sys.stdin in ready: # the shell is gone
            return

        if opened in ready:
            os.read(opened, 65536)
            until = time.monotonic() + 3

        try:
            if wait_while_busy(agent_socket):
                until = time.monotonic() + 3 # there could be more
        except OSError: # no gpg-agent
            pass


def main():
    signal.signal(signal.SIGINT, signal.SIG_DFL) # how gpg-agent stops it
    shell = connect()
    texts = {}
    reply("OK Pleased to meet you")

    for line in sys.stdin:
        command, _, value = line.rstrip("\n").partition(" ")
        command = command.upper()

        if command in TEXTS:
            texts[TEXTS[command]] = unquote(value)
            reply("OK")
        elif command == "OPTION" and value.startswith("owner="):
            # owner=pid/user host
            try:
                texts["reason"] = reason(int(re.split("[=/ ]", value)[1]))
            except (OSError, ValueError, IndexError): # it's gone, or not mine
                pass

            reply("OK")
        elif command == "GETPIN":
            answer = ask(shell, "pin", texts)
            repeated = "repeat" in texts

            # only for this one, the rest stays for the next try
            for name in ("error", "repeat", "repeatError"):
                texts.pop(name, None)

            if answer["answer"] != "ok":
                reply(CANCELED)
                continue

            if repeated:
                reply("S PIN_REPEATED")

            pin = answer["pin"].replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A")
            reply(*(["D " + pin] if pin else []), "OK")
        elif command in ("CONFIRM", "MESSAGE"):
            single = command == "MESSAGE" or "--one-button" in value
            answer = ask(shell, "message" if single else "confirm", texts)["answer"]
            texts.pop("error", None)
            reply({"ok": "OK", "notOk": NOT_CONFIRMED}.get(answer, CANCELED))
        elif command == "GETINFO":
            info = {"pid": str(os.getpid()), "flavor": "miseshell", "version": "1.0", "ttyinfo": "- - -"}.get(value)
            reply(*(["D " + info] if info else []), "OK")
        elif command == "RESET":
            texts = {name: text for name, text in texts.items() if name == "reason"}
            reply("OK")
        elif command == "BYE":
            reply("OK closing connection")
            break
        else:
            reply("OK") # OPTION and the ones that don't matter here


if sys.argv[1:] == ["--watch-touch"]:
    watch_touch()
else:
    main()
