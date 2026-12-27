#!/usr/bin/env python3
"""Use a real console the way a person does, through a pseudo-terminal.

BLOODY names the console's binary. Run by test-terminal.sh.
"""
import fcntl, os, re, select, signal, stat, struct, subprocess, sys, time

# Spelled out because Debian's python3-minimal has no `termios` or `pty`.
TIOCSWINSZ = 0x80087467 if sys.platform == "darwin" else 0x5414

class Console:
    def __init__(self, project, *args, command="console", columns=100, **env):
        self.pid, self.fd = os.forkpty()
        if self.pid == 0:
            # A shell's background jobs ignore Ctrl-C, and so would everything we start.
            signal.signal(signal.SIGINT, signal.SIG_DFL)
            os.environ.update({"TERM": "xterm", **env})
            os.execv(os.environ["BLOODY"], ["bloody", command, project, *args])
        fcntl.ioctl(self.fd, TIOCSWINSZ, struct.pack("HHHH", 24, columns, 0, 0))
        self.seen = ""

    def expect(self, wanted, seconds=90):
        """Wait for text that follows what earlier calls consumed, colours and cursor moves aside."""
        end = time.time() + seconds
        while True:
            plain = re.sub(r"\x1b\[[?0-9;]*[A-Za-z]", "", self.seen)
            at = plain.find(wanted)
            if at >= 0:
                self.seen = plain[at + len(wanted):]
                return plain[:at]
            left = end - time.time()
            if left <= 0 or not select.select([self.fd], [], [], left)[0]:
                sys.exit(f"test-terminal: expected {wanted!r}, got {plain!r}")
            try:
                data = os.read(self.fd, 65536)
            except OSError:
                sys.exit(f"test-terminal: expected {wanted!r}, but the console ended after {plain!r}")
            self.seen += data.decode(errors="replace")

    def type(self, keys):
        os.write(self.fd, keys.encode())

    def run(self, keys, wanted, seconds=90):
        """Type an entry and wait for its result, then for the prompt."""
        self.type(keys + "\r")
        self.expect("\r\n")
        before = self.expect(wanted, seconds)
        self.expect("> ")
        return before

    def end(self, keys="\x04", status=0):
        self.type(keys)
        end = time.time() + 10
        while time.time() < end:
            try:
                if select.select([self.fd], [], [], 0.1)[0]: os.read(self.fd, 65536)
            except OSError:
                pass
            done, got = os.waitpid(self.pid, os.WNOHANG)
            if done:
                assert os.waitstatus_to_exitcode(got) == status, f"exit status {got}"
                return
        sys.exit("test-terminal: the console didn't end")

def endless(value):
    """An entry that says when it runs, and never ends."""
    return '{ std.sys.Stdio.write_out("started\\n")?; loop { if ' + value + ' == 0 { break } } }'

def running(folder):
    """The programs being run from `folder`."""
    listed = subprocess.run(["ps", "-eo", "args"], capture_output=True, text=True).stdout
    return [l for l in listed.splitlines() if l.startswith(folder)]

LEFT, UP, DOWN, CTRL_C = "\x1b[D", "\x1b[A", "\x1b[B", "\x03"

def editing(shop, state):
    c = Console(shop)
    c.expect("> ")
    c.run("1 + 3" + LEFT * 4 + "0", "=> 13")
    # Two keys that arrive with the entry before them are kept for the next one.
    c.type("2 + 2\r3 + ")
    c.expect("=> 4")
    c.expect("3 + ")
    c.run("3", "=> 6")
    c.run(UP, "=> 6")
    c.type("total(\r")
    c.expect("... ")
    c.type("pen(), 2\r")
    c.run(")", "=> ")
    # A paste with a newline and a tab is one entry.
    c.type("\x1b[200~[7,\n\t8]\n\x1b[201~")
    c.expect("... ")
    c.run("", "=> [7, 8]")
    c.type("1 + (" + CTRL_C)
    c.expect("^C")
    c.expect("> ")
    c.run("40 + 2", "=> 42")
    c.run(" 5 + 50", "=> 55")
    c.end()

    [folder] = [os.path.join(state, "bloody/history")]
    [name] = os.listdir(folder)
    path = os.path.join(folder, name)
    saved = open(path).read()
    assert "total(\\npen(), 2\\n)\n" in saved and "40 + 2\n" in saved, saved
    assert "1 + (" not in saved and "5 + 50" not in saved, saved
    assert stat.S_IMODE(os.stat(path).st_mode) == 0o600 and stat.S_IMODE(os.stat(folder).st_mode) == 0o700

    c = Console(shop, columns=20)
    c.expect("> ")
    c.run(UP, "=> 42")
    c.run('"' + "x" * 30 + '"' + LEFT * 32 + "\x05\x7f\x7f" + 'y"', "=> " + "x" * 29 + "y")
    c.end("exit\r")

def stopping(shop, _):
    c = Console(shop)
    c.expect("> ")
    c.run("let kept = 5", "=> 5")
    for entry in [endless("pen().cents"), endless("kept")]:
        c.type(entry + "\r")
        c.expect("\r\n")
        c.expect("started")
        c.type(CTRL_C)
        c.expect("stopped.", 5)
        c.expect("> ")
        c.run("kept + 1", "=> 6")
    # While the compiler runs, nothing has started that could be stopped.
    c.type("kept + 100\r")
    c.expect("\r\n")
    time.sleep(0.1)
    c.type(CTRL_C)
    said = c.expect("> ", 10)
    assert "=>" not in said and "error" not in said, said
    c.run("kept + 2", "=> 7")
    c.end()

def database(notes, _):
    """DATABASE_URL names a PostgreSQL server. A stopped query must not hold up the next line."""
    c = Console(notes, "--env", "slow")
    c.expect("> ")
    c.run("count()", "=> ")
    c.type('{ std.sys.Stdio.write_out("started\\n")?; sql"SELECT 1::bigint FROM pg_sleep(60)".scalar<i64>()? }\r')
    c.expect("\r\n")
    c.expect("started")
    # Time for the query to reach the server.
    time.sleep(1)
    c.type(CTRL_C)
    c.expect("stopped.", 5)
    c.expect("> ")
    c.run("count()", "=> ", 10)
    c.end()

def completing(shop, _):
    c = Console(shop)
    c.expect("> ")
    c.run("let item = pen()", "=> ")
    c.type("wel\t")
    c.expect("welcome(")
    c.type("\t")
    c.expect("pub fn welcome(to: str) -> str needs { Mailer }")
    c.expect("> welcome(")
    c.run('"ada")', "=> not sent to ada")
    c.type("item.\t")
    c.expect("name: str")
    c.expect("cents: u64")
    c.expect("> item.")
    c.run("c\t", "=> 250")
    c.type("pen().na\t")
    c.expect("pen().name")
    c.run("", "=> pen")
    c.type("item.name.x" + CTRL_C)
    c.expect("^C")
    c.expect("> ")
    c.type("std.text.gr\t")
    c.expect("std.text.grapheme_")
    c.type(CTRL_C)
    c.expect("> ")
    # An edit of the project shows up at the next Tab.
    with open(os.path.join(shop, "main.blood"), "a") as f: f.write("\npub fn brand_new() -> u64 { 77 }\n")
    c.type("bran\t")
    c.expect("brand_new()")
    c.run("", "=> 77")
    # Through several values, inside a new one, and the console's own commands.
    with open(os.path.join(shop, "main.blood"), "a") as f:
        f.write("\n@derive(Show)\npub struct Maker { pub name: str, pub best: Item, pub items: Vec<Item> }\n"
                "\npub fn maker() -> Maker { Maker { name: \"ann\", best: pen(), items: [pen()] } }\n")
    c.run("let m = maker()", "=> ")
    c.type("m.best.c\t")
    c.expect("m.best.cents")
    c.run("", "=> 250")
    c.type("maker().items[0].c\t")
    c.expect("items[0].cents")
    c.run("", "=> 250")
    c.type('Item { name: "cap", \t')
    c.expect("cents: ")
    c.run("5 }", "=> Item { name: cap, cents: 5 }")
    c.type("va\t")
    c.expect("vars")
    c.run("", "m: ")
    # Tab still indents, and has nothing to say inside a string.
    c.type('"to\t"\r')
    c.expect("=> to")
    c.expect("> ")
    c.type("\x12elco")
    c.expect('(search: elco) welcome("ada")')
    c.run("", "=> not sent to ada")
    c.end()

def script(shop, _):
    """Ctrl-C stops a script, and the shell can tell."""
    path = os.path.join(os.path.dirname(shop), "endless.bloody")
    with open(path, "w") as f: f.write('std.sys.Stdio.write_out("started")?\nloop { if pen().cents == 0 { break } }\n')
    c = Console(path, shop, command="run")
    c.expect("started")
    c.type(CTRL_C)
    c.expect("stopped.", 5)
    c.end("", status=130)

def killing(shop, _):
    """What runs doesn't outlive a `bloody` that is killed.

    Without a terminal, which would end everything itself when it closes.
    """
    path = os.path.join(os.path.dirname(shop), "forever.bloody")
    with open(path, "w") as f: f.write(endless("pen().cents") + "\n")
    line = endless("pen().cents") + "\n"
    kept = "let kept = 5\n" + endless("kept") + "\n"
    for args, typed, sig, status in [(["run", path, shop], "", signal.SIGTERM, 143),
                                     (["console", shop], line, signal.SIGTERM, 143),
                                     (["console", shop], kept, signal.SIGKILL, -signal.SIGKILL)]:
        p = subprocess.Popen([os.environ["BLOODY"], *args], stdin=subprocess.PIPE, stdout=subprocess.PIPE, start_new_session=True)
        p.stdin.write(typed.encode())
        p.stdin.flush()
        while p.stdout.readline().strip() != b"started": assert p.poll() is None, args
        assert running(os.environ["XDG_CACHE_HOME"]), "nothing to kill"
        p.send_signal(sig)
        got = p.wait(10)
        assert got == status, f"{args}: exit status {got}"
        end = time.time() + 5
        while left := running(os.environ["XDG_CACHE_HOME"]):
            if time.time() > end: sys.exit(f"test-terminal: {args}: still running: {left}")
            time.sleep(0.1)

{"editing": editing, "completing": completing, "script": script, "killing": killing, "stopping": stopping, "database": database}[sys.argv[1]](sys.argv[2], os.environ.get("XDG_STATE_HOME"))
print(f"ok: terminal session, {sys.argv[1]}")
