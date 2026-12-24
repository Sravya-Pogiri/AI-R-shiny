"""Runs a generated R Shiny app on this computer so the preview shows real results.

The code was written by an LLM, so it is treated as untrusted: it runs in the
macOS sandbox, with a clean environment (no API keys), no access to the user's
home folder apart from installed R packages, writes limited to temporary
folders, and no network except Google Fonts (used by bslib themes).

Only for a generator running on the user's own computer. On a shared server
this would let users run code there, so `unavailable_reason` refuses.
"""

import atexit
import os
import re
import select
import shutil
import socket
import subprocess
import tempfile
import threading
import time
import urllib.request
from urllib.parse import urlparse

START_TIMEOUT = 45          # seconds to wait for the app to answer
MAX_LIFETIME = 30 * 60      # an app stops itself after this long
MAX_RUNNING = 3             # the oldest preview is stopped beyond this
SANDBOX_EXEC = "/usr/bin/sandbox-exec"
LOCAL_HOSTS = {"localhost", "127.0.0.1", "::1"}
FONT_HOSTS = {"fonts.googleapis.com:443", "fonts.gstatic.com:443"}

# The last matching rule wins.
_PROFILE = """(version 1)
(allow default)
(deny network-outbound)
(allow network-outbound (remote ip "localhost:*") (remote unix-socket))
(deny file-write*)
(allow file-write* (subpath "/private/tmp") (subpath "/private/var/folders") (subpath "/dev"))
(deny file-read-data (subpath (param "HOME")))
(allow file-read-data (subpath (string-append (param "HOME") "/Library/R")))
"""

_running = []
_lock = threading.Lock()
_proxy_port = None


def unavailable_reason(page_url):
    """Why a live preview cannot run here, or None when it can."""
    if urlparse(page_url or "").hostname not in LOCAL_HOSTS:
        return "The live preview only works when the generator runs on your own computer."
    if not shutil.which("Rscript"):
        return "The live preview needs R. Install it from https://cran.r-project.org, then restart the generator."
    if not os.path.exists(SANDBOX_EXEC):
        return "The live preview needs the macOS sandbox to run generated code safely, and it is not available here."
    return None


# --- Google Fonts filter ----------------------------------------------------

def _relay(a, b):
    while True:
        ready = select.select([a, b], [], [], 30)[0]
        if not ready:
            return
        for s in ready:
            data = s.recv(65536)
            if not data:
                return
            (b if s is a else a).sendall(data)


def _serve_proxy(client):
    try:
        client.settimeout(15)
        request = b""
        while b"\r\n\r\n" not in request:
            chunk = client.recv(4096)
            if not chunk or len(request) > 65536:
                return
            request += chunk
        method, target = request.split(b" ")[:2]
        target = target.decode("ascii", "ignore")
        if method != b"CONNECT" or target not in FONT_HOSTS:
            client.sendall(b"HTTP/1.1 403 Forbidden\r\n\r\n")
            return
        with socket.create_connection((target.rsplit(":", 1)[0], 443), 15) as upstream:
            client.sendall(b"HTTP/1.1 200 OK\r\n\r\n")
            _relay(client, upstream)
    except (OSError, ValueError):
        pass
    finally:
        client.close()


def _font_proxy():
    global _proxy_port
    if _proxy_port is None:
        server = socket.create_server(("127.0.0.1", 0))

        def loop():
            while True:
                conn, _ = server.accept()
                threading.Thread(target=_serve_proxy, args=(conn,), daemon=True).start()

        threading.Thread(target=loop, daemon=True).start()
        _proxy_port = server.getsockname()[1]
    return _proxy_port


# --- Running apps -----------------------------------------------------------

class Preview:
    """One running app. `error` is set when it could not start."""

    def __init__(self, code):
        self.code = code
        self.error = None
        self.url = None
        self.dir = tempfile.mkdtemp(prefix="shiny-preview-")
        self._log_path = os.path.join(self.dir, "preview.log")
        app_dir = os.path.join(self.dir, "app")
        os.mkdir(app_dir)
        with open(os.path.join(app_dir, "app.R"), "w", encoding="utf-8") as f:
            f.write(code)
        with socket.socket() as s:
            s.bind(("127.0.0.1", 0))
            port = s.getsockname()[1]
        home = os.path.realpath(os.path.expanduser("~"))
        # ragg, Shiny's default plot renderer, drops small Helvetica text on
        # standard-resolution screens, leaving multi-plot figures without axis
        # numbers or labels. R's own renderer draws it.
        run = (
            "options(shiny.useragg = FALSE); "
            f"later::later(function() shiny::stopApp(), {MAX_LIFETIME}); "
            f"shiny::runApp('.', port = {port}, host = '127.0.0.1', launch.browser = FALSE)"
        )
        with open(self._log_path, "wb") as log:
            self._proc = subprocess.Popen(
                [SANDBOX_EXEC, "-D", f"HOME={home}", "-p", _PROFILE, "Rscript", "-e", run],
                cwd=app_dir, stdout=log, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL,
                start_new_session=True,
                env={
                    "PATH": os.environ.get("PATH", "/usr/bin:/bin"),
                    "HOME": home,
                    "TMPDIR": self.dir,
                    "LANG": "en_US.UTF-8",
                    "https_proxy": f"http://127.0.0.1:{_font_proxy()}",
                    "no_proxy": "127.0.0.1,localhost",
                    "R_USER_CACHE_DIR": os.path.join(self.dir, "cache"),
                    "R_ENVIRON_USER": "/dev/null",
                    "R_PROFILE_USER": "/dev/null",
                    **{k: os.environ[k] for k in ("R_LIBS", "R_LIBS_USER") if k in os.environ},
                },
            )
        self._wait(f"http://127.0.0.1:{port}/")

    def _wait(self, url):
        deadline = time.time() + START_TIMEOUT
        opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))
        while time.time() < deadline and self.running:
            try:
                opener.open(url, timeout=10).read()
                self.url = url
                return
            except OSError:
                time.sleep(0.3)
        self.error = explain(self.log()) if not self.running else "The app did not respond in time."
        self.stop()

    @property
    def running(self):
        return self._proc.poll() is None

    def log(self):
        try:
            with open(self._log_path, encoding="utf-8", errors="replace") as f:
                return f.read()[-6000:]
        except OSError:
            return ""

    def stop(self):
        if self.running:
            try:
                os.killpg(self._proc.pid, 15)
                self._proc.wait(5)
            except subprocess.TimeoutExpired:
                os.killpg(self._proc.pid, 9)
                self._proc.wait(5)
            except ProcessLookupError:
                pass
        shutil.rmtree(self.dir, ignore_errors=True)


def explain(log):
    """The useful part of R's startup log."""
    missing = re.search(r"there is no package called .(\S+?)[’'\"]", log)
    if missing:
        pkg = missing.group(1)
        return f"The R package {pkg} is not installed on this computer. Install it in R, then run the app again."
    start = log.find("Error")
    return log[start:].strip()[:1500] if start != -1 else (log.strip()[-1500:] or "R stopped without a message.")


def start(code):
    preview = Preview(code)
    if preview.error is None:
        with _lock:
            _running[:] = [p for p in _running if p.running]
            _running.append(preview)
            extra = _running[:-MAX_RUNNING]
            del _running[:-MAX_RUNNING]
        for old in extra:
            old.stop()
    return preview


def stop_all():
    with _lock:
        previews, _running[:] = list(_running), []
    for p in previews:
        p.stop()


atexit.register(stop_all)
