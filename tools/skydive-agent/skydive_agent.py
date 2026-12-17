#!/usr/bin/env python3
"""Skydive desktop agent: the resident program on the computer being controlled.

Implements the remote-agent protocol in ../../SKYDIVE_PROTOCOL.md:
WebSocket ws://address:8765/skydive, pairing code -> long-term token,
HMAC challenge-response on hello, screenshot/action/stop messages, and
the safety gate (forbidden list, per-item high-risk confirmation)
enforced again at the execution end. Standard library only.

Screenshots and typed text are never written to disk or logs: a capture
goes through a temp file that is deleted immediately after reading.
"""

import argparse
import base64
import hashlib
import hmac
import ipaddress
import json
import os
import platform
import re
import secrets
import shutil
import signal
import socket
import socketserver
import subprocess
import sys
import tempfile
import threading
import time

VERSION = "0.1.0"
DEFAULT_PORT = 8765
MAX_MESSAGE_BYTES = 1 << 20
MAX_SCREENSHOT_BYTES = 16 << 20
MAX_TYPE_CHARS = 10000
HELLO_TIMEOUT_SECONDS = 15
PAIRING_TTL_SECONDS = 600
PAIRING_MAX_ATTEMPTS = 5
ACTION_TIMEOUT_SECONDS = 15

# Same lists as the client gate (ai_internal_apps.dart); the execution
# end re-checks so a compromised or buggy client cannot skip them.
FORBIDDEN_WORDS = [
    "绕过验证码", "人机验证", "批量注册", "刷量",
    "未经授权访问", "盗取", "破解密码", "captcha",
]
HIGH_RISK_WORDS = [
    "付款", "支付", "转账", "下单", "删除", "发送", "密码", "验证码",
    "安装", "卸载", "系统设置",
    "pay", "delete", "send", "password", "install",
]
# A client must never ask the agent to waive confirmation.
CONFIRM_WAIVER_FIELDS = ("auto_confirm", "no_confirm", "skip_confirm",
                         "confirm_waived", "bypass_confirm")
ACTION_TYPES = ("click", "double_click", "type", "key", "scroll",
                "open_app", "wait", "done", "confirm_needed")


def log(message):
    print("[skydive-agent] %s" % message, flush=True)


def pixel(normalized, extent):
    """Mirror the client's aiSkydivePixel: 0-1000 -> screen pixels."""
    if extent <= 0:
        return normalized
    clamped = max(0, min(1000, normalized))
    return max(0, min(extent - 1, round(clamped * extent / 1000)))


def effective_type(action):
    """Recover the type the server rewrote to confirm_needed."""
    raw = str(action.get("type") or action.get("action") or "").strip()
    if raw != "confirm_needed":
        return raw
    if str(action.get("app") or action.get("application") or "").strip():
        return "open_app"
    if action.get("x") is not None and action.get("y") is not None:
        return "click"
    if str(action.get("text") or action.get("input") or "").strip():
        return "type"
    return raw


def action_text(action):
    parts = [action.get("description"), action.get("reason"),
             action.get("text") or action.get("input"),
             action.get("app") or action.get("application")]
    return " ".join(str(p) for p in parts if p)


def is_forbidden(text):
    lower = text.lower()
    return any(word in lower for word in FORBIDDEN_WORDS)


def is_high_risk(action, text):
    if str(action.get("risk") or "").strip().lower() == "high":
        return True
    if str(action.get("type") or "").strip() == "confirm_needed":
        return True
    if action.get("confirm") is True:
        return True
    lower = text.lower()
    return any(word in lower for word in HIGH_RISK_WORDS)


def token_proof(token, nonce):
    return hmac.new(token.encode("utf-8"), nonce.encode("utf-8"),
                    hashlib.sha256).hexdigest()


def default_config_path():
    home = os.environ.get("SKYDIVE_AGENT_HOME")
    base = home if home else os.path.join(os.path.expanduser("~"),
                                         ".skydive-agent")
    return os.path.join(base, "config.json")


class AgentConfig:
    """Long-term pairing token on disk (0600); pairing code in memory."""

    def __init__(self, path, pairing_ttl=PAIRING_TTL_SECONDS):
        self.path = path
        self.pairing_ttl = pairing_ttl
        self.token = None
        self._pairing_code = None
        self._pairing_expires = 0.0
        self._pairing_attempts = 0
        self._load()

    def _load(self):
        try:
            with open(self.path, "r", encoding="utf-8") as fh:
                data = json.load(fh)
            token = data.get("token")
            if isinstance(token, str) and len(token) >= 32:
                self.token = token
        except (OSError, ValueError):
            self.token = None

    def _save(self):
        directory = os.path.dirname(os.path.abspath(self.path))
        os.makedirs(directory, exist_ok=True)
        tmp = self.path + ".tmp"
        fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
        try:
            os.write(fd, json.dumps({"token": self.token}).encode("utf-8"))
        finally:
            os.close(fd)
        os.replace(tmp, self.path)
        try:
            os.chmod(self.path, 0o600)
        except OSError:
            pass

    @property
    def paired(self):
        return self.token is not None

    def reset(self):
        self.token = None
        try:
            os.remove(self.path)
        except OSError:
            pass
        return self.new_pairing_code()

    def new_pairing_code(self):
        self._pairing_code = "%06d" % secrets.randbelow(1000000)
        self._pairing_expires = time.time() + self.pairing_ttl
        self._pairing_attempts = 0
        return self._pairing_code

    def pairing_code(self):
        if self.paired:
            return None
        if (self._pairing_code is None
                or time.time() > self._pairing_expires):
            return self.new_pairing_code()
        return self._pairing_code

    def try_pair(self, code):
        """Return (token, error). Code is single-use and rate-limited."""
        if self.paired:
            return None, "already_paired: reset pairing on the agent first"
        current = self.pairing_code()
        supplied = re.sub(r"[\s-]", "", str(code or ""))
        if not hmac.compare_digest(supplied, current):
            self._pairing_attempts += 1
            if self._pairing_attempts >= PAIRING_MAX_ATTEMPTS:
                fresh = self.new_pairing_code()
                log("pairing code invalidated after too many attempts; "
                    "new code %s-%s" % (fresh[:3], fresh[3:]))
            return None, "pairing_failed: wrong or expired pairing code"
        self.token = secrets.token_urlsafe(32)
        self._pairing_code = None
        self._save()
        return self.token, None

    def verify_proof(self, nonce, proof):
        if not self.paired or not nonce or not proof:
            return False
        expected = token_proof(self.token, nonce)
        return hmac.compare_digest(str(proof).strip().lower(), expected)


class DriverError(Exception):
    pass


class PlatformDriver:
    """Screenshot + fixed actions per OS, mirroring the local client
    drivers (osascript / PowerShell / xdotool). Every failure is a
    human-readable DriverError, never a crash of the agent."""

    def __init__(self, system=None):
        self.system = system or platform.system()  # Darwin/Windows/Linux
        self._proc = None
        self._proc_lock = threading.Lock()
        self._extent = None
        self._perm_cache = (0.0, None)

    @property
    def platform_name(self):
        return {"Darwin": "macos", "Windows": "windows",
                "Linux": "linux"}.get(self.system, self.system.lower())

    def stop_current(self):
        with self._proc_lock:
            proc, self._proc = self._proc, None
        if proc is not None and proc.poll() is None:
            try:
                proc.kill()
            except OSError:
                pass

    def _run(self, argv, timeout=ACTION_TIMEOUT_SECONDS):
        try:
            proc = subprocess.Popen(argv, stdout=subprocess.PIPE,
                                    stderr=subprocess.PIPE, text=True)
        except FileNotFoundError:
            raise DriverError("tool not found: %s" % argv[0])
        with self._proc_lock:
            self._proc = proc
        try:
            out, err = proc.communicate(timeout=timeout)
        except subprocess.TimeoutExpired:
            proc.kill()
            raise DriverError("action timed out: %s" % argv[0])
        finally:
            with self._proc_lock:
                if self._proc is proc:
                    self._proc = None
        if proc.returncode != 0:
            detail = (err or out or "").strip().splitlines()
            raise DriverError(detail[0] if detail else
                              "%s exited %d (permission not granted?)"
                              % (argv[0], proc.returncode))
        return out

    # -- screen -----------------------------------------------------
    def screen_extent(self):
        if self._extent:
            return self._extent
        try:
            if self.system == "Darwin":
                out = self._run(["osascript", "-e",
                                 'tell application "Finder" to get bounds '
                                 'of window of desktop'])
                parts = [int(p.strip()) for p in out.split(",")]
                self._extent = (parts[2], parts[3])
            elif self.system == "Windows":
                out = self._run(["powershell", "-NoProfile", "-Command",
                                 "Add-Type -AssemblyName "
                                 "System.Windows.Forms;"
                                 "$b=[System.Windows.Forms.Screen]::"
                                 "PrimaryScreen.Bounds;"
                                 '"$($b.Width)x$($b.Height)"'])
                match = re.search(r"(\d+)x(\d+)", out)
                self._extent = (int(match.group(1)), int(match.group(2)))
            elif self.system == "Linux":
                out = self._run(["xdotool", "getdisplaygeometry"])
                width, height = out.split()
                self._extent = (int(width), int(height))
        except Exception:
            return (0, 0)
        return self._extent

    def permissions(self):
        now = time.time()
        cached_at, cached = self._perm_cache
        if cached is not None and now - cached_at < 60:
            return cached
        screen = control = False
        try:
            if self.system == "Darwin":
                out = self._run(
                    ["osascript", "-e",
                     'tell application "System Events" to return '
                     'UI elements enabled'], timeout=8)
                control = out.strip().lower() == "true"
                try:
                    self.screenshot_png()
                    screen = True
                except DriverError:
                    screen = False
            elif self.system == "Windows":
                screen = control = True
            elif self.system == "Linux":
                control = shutil.which("xdotool") is not None
                screen = any(shutil.which(tool) for tool in
                             ("scrot", "gnome-screenshot", "import"))
                if os.environ.get("WAYLAND_DISPLAY") and \
                        not os.environ.get("DISPLAY"):
                    control = False
        except Exception:
            screen = control = False
        result = {"screen": bool(screen), "control": bool(control)}
        self._perm_cache = (now, result)
        return result

    def screenshot_png(self):
        fd, path = tempfile.mkstemp(prefix="skydive-agent-", suffix=".png")
        os.close(fd)
        try:
            if self.system == "Darwin":
                self._run(["screencapture", "-x", path])
            elif self.system == "Windows":
                script = (
                    "Add-Type -AssemblyName System.Windows.Forms;"
                    "Add-Type -AssemblyName System.Drawing;"
                    "$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;"
                    "$bmp=New-Object System.Drawing.Bitmap "
                    "$b.Width,$b.Height;"
                    "$g=[System.Drawing.Graphics]::FromImage($bmp);"
                    "$g.CopyFromScreen($b.Location,"
                    "[System.Drawing.Point]::Empty,$b.Size);"
                    "$bmp.Save('%s');" % path.replace("'", "''"))
                self._run(["powershell", "-NoProfile", "-Command", script])
            elif self.system == "Linux":
                done = False
                for argv in (["scrot", "--overwrite", path],
                             ["gnome-screenshot", "-f", path],
                             ["import", "-window", "root", path]):
                    if shutil.which(argv[0]) is None:
                        continue
                    try:
                        self._run(argv)
                        done = True
                        break
                    except DriverError:
                        continue
                if not done:
                    raise DriverError(
                        "screenshot failed: install scrot, "
                        "gnome-screenshot or ImageMagick (import)")
            else:
                raise DriverError("unsupported platform: %s" % self.system)
            with open(path, "rb") as fh:
                data = fh.read()
            if not data:
                raise DriverError(
                    "screenshot empty: screen-recording permission "
                    "probably not granted to the agent")
            if len(data) > MAX_SCREENSHOT_BYTES:
                raise DriverError("screenshot too large")
            return data
        finally:
            try:
                os.remove(path)
            except OSError:
                pass

    # -- actions ----------------------------------------------------
    @staticmethod
    def _escape_apple(value):
        return value.replace("\\", "\\\\").replace('"', '\\"')

    @staticmethod
    def _escape_sendkeys(value):
        out = []
        for ch in value:
            out.append("{%s}" % ch if ch in "+^%~(){}[]" else ch)
        return "".join(out).replace("'", "''")

    def click(self, x, y, double=False):
        if self.system == "Darwin":
            verb = "double click" if double else "click"
            self._run(["osascript", "-e",
                       'tell application "System Events" to %s at '
                       "{%d, %d}" % (verb, x, y)])
        elif self.system == "Windows":
            script = (
                "Add-Type -AssemblyName System.Windows.Forms;"
                "[System.Windows.Forms.Cursor]::Position="
                "New-Object System.Drawing.Point(%d,%d);"
                'Add-Type -MemberDefinition "[DllImport('
                '\\"user32.dll\\")] public static extern void '
                'mouse_event(int f,int x,int y,int d,int e);" '
                "-Name M -Namespace W;"
                "[W.M]::mouse_event(0x02,0,0,0,0);"
                "[W.M]::mouse_event(0x04,0,0,0,0);" % (x, y))
            if double:
                script += ("[W.M]::mouse_event(0x02,0,0,0,0);"
                           "[W.M]::mouse_event(0x04,0,0,0,0);")
            self._run(["powershell", "-NoProfile", "-Command", script])
        elif self.system == "Linux":
            argv = ["xdotool", "mousemove", str(x), str(y), "click"]
            if double:
                argv += ["--repeat", "2"]
            argv.append("1")
            self._run(argv)
        else:
            raise DriverError("unsupported platform: %s" % self.system)

    def type_text(self, text):
        if self.system == "Darwin":
            self._run(["osascript", "-e",
                       'tell application "System Events" to keystroke '
                       '"%s"' % self._escape_apple(text)])
        elif self.system == "Windows":
            self._run(["powershell", "-NoProfile", "-Command",
                       "Add-Type -AssemblyName System.Windows.Forms;"
                       "[System.Windows.Forms.SendKeys]::SendWait('%s')"
                       % self._escape_sendkeys(text)])
        elif self.system == "Linux":
            self._run(["xdotool", "type", "--", text])
        else:
            raise DriverError("unsupported platform: %s" % self.system)

    def key(self, key):
        name = key.strip().lower()
        if self.system == "Darwin":
            codes = {"enter": 36, "return": 36, "tab": 48, "space": 49,
                     "delete": 51, "backspace": 51, "esc": 53,
                     "escape": 53, "left": 123, "right": 124,
                     "down": 125, "up": 126}
            if name in codes:
                script = ('tell application "System Events" to key code %d'
                          % codes[name])
            elif len(key.strip()) == 1:
                script = ('tell application "System Events" to keystroke '
                          '"%s"' % self._escape_apple(key.strip()))
            else:
                raise DriverError("unsupported key: %s" % key)
            self._run(["osascript", "-e", script])
        elif self.system == "Windows":
            send = {"enter": "{ENTER}", "return": "{ENTER}", "tab": "{TAB}",
                    "esc": "{ESC}", "escape": "{ESC}", "backspace": "{BS}",
                    "delete": "{DEL}", "up": "{UP}", "down": "{DOWN}",
                    "left": "{LEFT}", "right": "{RIGHT}", "space": " "}
            value = send.get(name)
            if value is None and len(key.strip()) == 1:
                value = self._escape_sendkeys(key.strip())
            if value is None:
                raise DriverError("unsupported key: %s" % key)
            self._run(["powershell", "-NoProfile", "-Command",
                       "Add-Type -AssemblyName System.Windows.Forms;"
                       "[System.Windows.Forms.SendKeys]::SendWait('%s')"
                       % value.replace("'", "''")])
        elif self.system == "Linux":
            names = {"enter": "Return", "return": "Return", "esc": "Escape",
                     "escape": "Escape", "backspace": "BackSpace",
                     "delete": "Delete", "up": "Up", "down": "Down",
                     "left": "Left", "right": "Right", "space": "space",
                     "tab": "Tab"}
            value = names.get(name, key.strip())
            if not re.fullmatch(r"[A-Za-z0-9_+-]{1,32}", value):
                raise DriverError("unsupported key: %s" % key)
            self._run(["xdotool", "key", value])
        else:
            raise DriverError("unsupported platform: %s" % self.system)

    def scroll(self, up, amount=3):
        amount = max(1, min(10, int(amount)))
        if self.system == "Darwin":
            code = 126 if up else 125
            self._run(["osascript", "-e",
                       'tell application "System Events" to repeat %d '
                       "times\nkey code %d\nend repeat" % (amount, code)])
        elif self.system == "Windows":
            delta = 120 * amount * (1 if up else -1)
            self._run(["powershell", "-NoProfile", "-Command",
                       'Add-Type -MemberDefinition "[DllImport('
                       '\\"user32.dll\\")] public static extern void '
                       'mouse_event(int f,int x,int y,int d,int e);" '
                       "-Name M -Namespace W;"
                       "[W.M]::mouse_event(0x0800,0,0,%d,0);" % delta])
        elif self.system == "Linux":
            self._run(["xdotool", "click", "--repeat", str(amount),
                       "4" if up else "5"])
        else:
            raise DriverError("unsupported platform: %s" % self.system)

    def open_app(self, app):
        app = app.strip()
        if not app or len(app) > 128 or \
                re.search(r"[;&|`$<>\n\r/\\]", app):
            raise DriverError("invalid app name: %r" % app)
        if self.system == "Darwin":
            self._run(["osascript", "-e",
                       'tell application "%s" to activate'
                       % self._escape_apple(app)])
        elif self.system == "Windows":
            self._run(["powershell", "-NoProfile", "-Command",
                       "Start-Process '%s'" % app.replace("'", "''")])
        elif self.system == "Linux":
            exe = shutil.which(app)
            if exe is None:
                raise DriverError("app not found on PATH: %s" % app)
            subprocess.Popen([exe], stdout=subprocess.DEVNULL,
                             stderr=subprocess.DEVNULL,
                             start_new_session=True)
        else:
            raise DriverError("unsupported platform: %s" % self.system)


class Agent:
    """Protocol state machine, transport-independent for testing."""

    def __init__(self, config, driver, name=None, dry_run=False):
        self.config = config
        self.driver = driver
        self.name = name or socket.gethostname()
        self.dry_run = dry_run
        self.stopped = threading.Event()
        self._controller = None
        self._lock = threading.Lock()

    def health(self):
        return {"ok": True, "service": "skydive-agent",
                "version": VERSION, "name": self.name,
                "platform": self.driver.platform_name,
                "paired": self.config.paired, "dry_run": self.dry_run}

    def ready_message(self):
        width, height = self.driver.screen_extent()
        return {"kind": "ready", "name": self.name,
                "platform": self.driver.platform_name,
                "version": VERSION,
                "screen": {"width": width, "height": height},
                "permissions": self.driver.permissions(),
                "dry_run": self.dry_run}

    def stop(self):
        self.stopped.set()
        self.driver.stop_current()

    def release_controller(self, session_id):
        with self._lock:
            if self._controller == session_id:
                self._controller = None
                self.stop()  # disconnect means stop, per protocol
                log("controller disconnected; stopped")

    def handle(self, session, message):
        """session: dict with id/nonce/authed. Returns reply dict or None."""
        if not isinstance(message, dict):
            return {"kind": "error", "error": "message must be an object"}
        kind = str(message.get("kind") or "").strip()

        if kind == "pair":
            if session.get("authed"):
                return {"kind": "error", "error": "already authenticated"}
            token, error = self.config.try_pair(message.get("code"))
            if error:
                return {"kind": "error", "error": error}
            log("paired with a new controller")
            return {"kind": "paired", "token": token,
                    "name": self.name,
                    "platform": self.driver.platform_name}

        if kind == "hello":
            if not self.config.paired:
                return {"kind": "error",
                        "error": "not_paired: pair with the code shown "
                                 "on the agent first"}
            proof = message.get("token_proof")
            if not self.config.verify_proof(session.get("nonce"), proof):
                return {"kind": "error",
                        "error": "unauthorized: bad token proof"}
            with self._lock:
                if self._controller not in (None, session["id"]):
                    return {"kind": "error",
                            "error": "busy: another controller is connected"}
                self._controller = session["id"]
            session["authed"] = True
            self.stopped.clear()
            log("controller authenticated")
            return self.ready_message()

        if kind == "stop":
            self.stop()
            session["authed"] = False
            with self._lock:
                if self._controller == session["id"]:
                    self._controller = None
            log("stop requested")
            return {"kind": "stopped"}

        if not session.get("authed"):
            if kind == "action":
                return {"kind": "action_result", "ok": False,
                        "error": "unauthorized: hello first"}
            return {"kind": "error", "error": "unauthorized: hello first"}

        if kind == "screenshot":
            if self.dry_run:
                return {"kind": "error",
                        "error": "dry_run: screenshot disabled"}
            try:
                png = self.driver.screenshot_png()
            except DriverError as exc:
                return {"kind": "error", "error": str(exc)}
            return {"kind": "screenshot",
                    "png_base64": base64.b64encode(png).decode("ascii")}

        if kind == "action":
            return self.execute_action(message.get("action"))

        return {"kind": "error", "error": "unknown kind: %s" % kind}

    def execute_action(self, action):
        def fail(error, code=None):
            reply = {"kind": "action_result", "ok": False, "error": error}
            if code:
                reply["code"] = code
            return reply

        if not isinstance(action, dict):
            return fail("action must be an object")
        if self.stopped.is_set():
            return fail("stopped: reconnect with hello to resume",
                        "stopped")
        for field in CONFIRM_WAIVER_FIELDS:
            if action.get(field):
                return fail("confirmation cannot be waived on the agent",
                            "confirm_waiver_rejected")
        kind = effective_type(action)
        if kind not in ACTION_TYPES or kind == "confirm_needed":
            return fail("unsupported action type: %s" % (kind or "(empty)"))
        text = action_text(action)
        if is_forbidden(text):
            log("refused forbidden action: %s" % kind)
            return fail("forbidden action refused by agent safety gate",
                        "forbidden")
        if is_high_risk(action, text) and action.get("confirmed") is not True:
            return fail("high-risk action needs per-item user confirmation "
                        "in the client, then resend with confirmed:true",
                        "confirm_required")
        dry = self.dry_run or action.get("dry_run") is True
        try:
            detail = self._dispatch(kind, action, dry)
        except DriverError as exc:
            return fail(str(exc))
        except (TypeError, ValueError) as exc:
            return fail("invalid action: %s" % exc)
        log("action %s %s" % (kind, "(dry-run)" if dry else "done"))
        reply = {"kind": "action_result", "ok": True, "error": None}
        if dry:
            reply["dry_run"] = True
        if detail:
            reply["detail"] = detail
        return reply

    def _coords(self, action, dry=False):
        x, y = action.get("x"), action.get("y")
        if not isinstance(x, (int, float)) or \
                not isinstance(y, (int, float)):
            raise DriverError("click needs numeric x/y")
        space = str(action.get("coordinate_space") or
                    "normalized_0_1000").strip()
        if space == "pixel":
            return int(x), int(y)
        if space != "normalized_0_1000":
            raise DriverError("unknown coordinate_space: %s" % space)
        if not (0 <= x <= 1000 and 0 <= y <= 1000):
            raise DriverError("normalized x/y must be within 0-1000")
        width, height = self.driver.screen_extent()
        if width <= 0 or height <= 0:
            if dry:
                return int(round(x)), int(round(y))
            raise DriverError("screen size unknown on agent; cannot "
                              "convert normalized coordinates")
        return pixel(int(round(x)), width), pixel(int(round(y)), height)

    def _dispatch(self, kind, action, dry):
        if kind == "done":
            return "done"
        if kind == "wait":
            seconds = action.get("seconds", action.get("duration_seconds"))
            if seconds is None and action.get("duration_ms") is not None:
                seconds = float(action["duration_ms"]) / 1000.0
            seconds = 2.0 if seconds is None else float(seconds)
            seconds = max(0.0, min(30.0, seconds))
            if dry:
                return "wait %.1fs (dry-run)" % seconds
            if self.stopped.wait(timeout=seconds):
                raise DriverError("wait interrupted by stop")
            return "waited %.1fs" % seconds
        if kind in ("click", "double_click"):
            x, y = self._coords(action, dry=dry)
            if not dry:
                self.driver.click(x, y, double=(kind == "double_click"))
            return "%s at %d,%d" % (kind, x, y)
        if kind == "type":
            text = str(action.get("text") or action.get("input") or "")
            if not text:
                raise DriverError("type needs text")
            if len(text) > MAX_TYPE_CHARS:
                raise DriverError("type text too long")
            if not dry:
                self.driver.type_text(text)
            return "typed %d chars" % len(text)
        if kind == "key":
            key = str(action.get("key") or action.get("keys") or
                      action.get("text") or "").strip()
            if not key:
                raise DriverError("key needs key (or text) field")
            if not dry:
                self.driver.key(key)
            return "key %s" % key
        if kind == "scroll":
            text = str(action.get("text") or "").lower()
            delta = action.get("delta_y", action.get("amount"))
            up = "up" in text or "上" in text
            amount = 3
            if delta is not None:
                amount = abs(int(delta))
                if float(delta) < 0:
                    up = True
                elif float(delta) > 0 and "up" not in text:
                    up = False
            if not dry:
                self.driver.scroll(up, amount)
            return "scroll %s x%d" % ("up" if up else "down", amount)
        if kind == "open_app":
            app = str(action.get("app") or
                      action.get("application") or "").strip()
            if not app or len(app) > 128 or \
                    re.search(r"[;&|`$<>\n\r/\\]", app):
                raise DriverError("invalid app name: %r" % app)
            if not dry:
                self.driver.open_app(app)
            return "open_app %s" % app
        raise DriverError("unsupported action type: %s" % kind)


# -- WebSocket transport (RFC 6455 subset, stdlib only) -------------

WS_GUID = "258EAFA5-E914-47DA-95CA-C5AB0DC85B11"


def ws_accept_key(key):
    digest = hashlib.sha1((key + WS_GUID).encode("ascii")).digest()
    return base64.b64encode(digest).decode("ascii")


def encode_frame(payload, opcode=0x1):
    if isinstance(payload, str):
        payload = payload.encode("utf-8")
    header = bytearray([0x80 | opcode])
    length = len(payload)
    if length < 126:
        header.append(length)
    elif length < 65536:
        header.append(126)
        header += length.to_bytes(2, "big")
    else:
        header.append(127)
        header += length.to_bytes(8, "big")
    return bytes(header) + payload


def decode_frame_header(data):
    """Parse a frame header; returns (fin, opcode, masked, length, used)."""
    if len(data) < 2:
        return None
    fin = bool(data[0] & 0x80)
    opcode = data[0] & 0x0F
    masked = bool(data[1] & 0x80)
    length = data[1] & 0x7F
    used = 2
    if length == 126:
        if len(data) < used + 2:
            return None
        length = int.from_bytes(data[used:used + 2], "big")
        used += 2
    elif length == 127:
        if len(data) < used + 8:
            return None
        length = int.from_bytes(data[used:used + 8], "big")
        used += 8
    return fin, opcode, masked, length, used


def unmask(payload, mask):
    return bytes(byte ^ mask[i % 4] for i, byte in enumerate(payload))


class _Handler(socketserver.BaseRequestHandler):
    agent = None  # set on server instance

    def _read_exact(self, count):
        chunks = []
        remaining = count
        while remaining > 0:
            chunk = self.request.recv(remaining)
            if not chunk:
                raise ConnectionError("peer closed")
            chunks.append(chunk)
            remaining -= len(chunk)
        return b"".join(chunks)

    def _read_http_head(self):
        data = b""
        while b"\r\n\r\n" not in data:
            chunk = self.request.recv(4096)
            if not chunk:
                return None, {}
            data += chunk
            if len(data) > 65536:
                return None, {}
        head = data.split(b"\r\n\r\n", 1)[0].decode("iso-8859-1")
        lines = head.split("\r\n")
        headers = {}
        for line in lines[1:]:
            if ":" in line:
                name, value = line.split(":", 1)
                headers[name.strip().lower()] = value.strip()
        return lines[0], headers

    def _send_http(self, status, body, content_type="application/json"):
        payload = body.encode("utf-8") if isinstance(body, str) else body
        head = ("HTTP/1.1 %s\r\nContent-Type: %s\r\nContent-Length: %d\r\n"
                "Connection: close\r\n\r\n"
                % (status, content_type, len(payload)))
        self.request.sendall(head.encode("ascii") + payload)

    def handle(self):
        agent = self.server.agent
        self.request.settimeout(HELLO_TIMEOUT_SECONDS)
        try:
            request_line, headers = self._read_http_head()
        except (ConnectionError, socket.timeout, OSError):
            return  # e.g. the client's bare TCP reachability probe
        if not request_line:
            return
        parts = request_line.split(" ")
        if len(parts) < 2:
            self._send_http("400 Bad Request", '{"ok":false}')
            return
        method, path = parts[0], parts[1].split("?", 1)[0]
        if method == "GET" and path in ("/health", "/healthz"):
            self._send_http("200 OK", json.dumps(agent.health()))
            return
        if path != "/skydive" or \
                headers.get("upgrade", "").lower() != "websocket" or \
                not headers.get("sec-websocket-key"):
            self._send_http("404 Not Found",
                            '{"ok":false,"error":"use GET /health or '
                            'WebSocket /skydive"}')
            return
        accept = ws_accept_key(headers["sec-websocket-key"])
        self.request.sendall(
            ("HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\n"
             "Connection: Upgrade\r\nSec-WebSocket-Accept: %s\r\n\r\n"
             % accept).encode("ascii"))
        self._ws_loop(agent)

    def _ws_send(self, obj):
        self.request.sendall(encode_frame(json.dumps(obj)))

    def _ws_loop(self, agent):
        session = {"id": secrets.token_hex(8),
                   "nonce": secrets.token_urlsafe(24), "authed": False}
        try:
            self._ws_send({"kind": "challenge", "nonce": session["nonce"],
                           "paired": agent.config.paired,
                           "name": agent.name, "version": VERSION})
            fragments = b""
            while True:
                if not session["authed"]:
                    self.request.settimeout(HELLO_TIMEOUT_SECONDS)
                else:
                    self.request.settimeout(None)
                head = self._read_exact(2)
                parsed = decode_frame_header(head)
                fin, opcode, masked, length, used = parsed
                if length == 126:
                    length = int.from_bytes(self._read_exact(2), "big")
                elif length == 127:
                    length = int.from_bytes(self._read_exact(8), "big")
                if length > MAX_MESSAGE_BYTES:
                    self._ws_send({"kind": "error",
                                   "error": "message too large"})
                    return
                mask = self._read_exact(4) if masked else b""
                payload = self._read_exact(length) if length else b""
                if masked:
                    payload = unmask(payload, mask)
                if opcode == 0x8:  # close
                    try:
                        self.request.sendall(encode_frame(b"", opcode=0x8))
                    except OSError:
                        pass
                    return
                if opcode == 0x9:  # ping
                    self.request.sendall(encode_frame(payload, opcode=0xA))
                    continue
                if opcode == 0xA:  # pong
                    continue
                if opcode not in (0x0, 0x1, 0x2):
                    return
                fragments += payload
                if not fin:
                    continue
                raw, fragments = fragments, b""
                try:
                    message = json.loads(raw.decode("utf-8"))
                except (ValueError, UnicodeDecodeError):
                    self._ws_send({"kind": "error",
                                   "error": "message must be JSON"})
                    continue
                reply = agent.handle(session, message)
                if reply is not None:
                    self._ws_send(reply)
                if isinstance(message, dict) and \
                        message.get("kind") == "stop":
                    return
        except (ConnectionError, socket.timeout, OSError):
            pass
        finally:
            agent.release_controller(session["id"])


class AgentServer(socketserver.ThreadingTCPServer):
    daemon_threads = True
    allow_reuse_address = True

    def __init__(self, address, agent):
        self.agent = agent
        super().__init__(address, _Handler)


def check_bind_host(host, allow_public=False):
    """Refuse to expose the agent on a public address by accident."""
    if host in ("0.0.0.0", "::", ""):
        return ("binding all interfaces: reachable on the LAN/VPN; "
                "never port-forward this port to the internet")
    try:
        addr = ipaddress.ip_address(host)
    except ValueError:
        return None  # hostname; resolved by the OS at bind time
    if addr.is_loopback or addr.is_private or addr.is_link_local:
        return None
    if not allow_public:
        raise SystemExit(
            "refusing to bind public address %s; use a LAN/VPN address, "
            "or pass --allow-public if you really mean it" % host)
    return "WARNING: binding a public address; this is strongly discouraged"


def main(argv=None):
    parser = argparse.ArgumentParser(
        description="Skydive desktop agent (see README.md)")
    parser.add_argument("--host", default="127.0.0.1",
                        help="bind address (default loopback only)")
    parser.add_argument("--lan", action="store_true",
                        help="bind 0.0.0.0 so LAN/VPN clients can reach it")
    parser.add_argument("--allow-public", action="store_true",
                        help="allow binding a public IP (discouraged)")
    parser.add_argument("--port", type=int, default=DEFAULT_PORT)
    parser.add_argument("--name", default=None,
                        help="display name (default: hostname)")
    parser.add_argument("--config", default=None,
                        help="token file (default ~/.skydive-agent/"
                             "config.json)")
    parser.add_argument("--dry-run", action="store_true",
                        help="validate actions but never execute them")
    parser.add_argument("--reset-pairing", action="store_true",
                        help="revoke the saved token and issue a new "
                             "pairing code")
    parser.add_argument("--stop-file", default=None,
                        help="stop the agent when this file appears "
                             "(local physical stop for scripts/tray)")
    args = parser.parse_args(argv)

    host = "0.0.0.0" if args.lan else args.host
    warning = check_bind_host(host, allow_public=args.allow_public)
    config = AgentConfig(args.config or default_config_path())
    if args.reset_pairing:
        config.reset()
        log("pairing reset; previous token revoked")
    agent = Agent(config, PlatformDriver(), name=args.name,
                  dry_run=args.dry_run)
    server = AgentServer((host, args.port), agent)

    def shutdown(signum=None, frame=None):
        log("stopping (local stop)")
        agent.stop()
        threading.Thread(target=server.shutdown, daemon=True).start()

    for sig in (signal.SIGINT, signal.SIGTERM):
        try:
            signal.signal(sig, shutdown)
        except (ValueError, OSError, AttributeError):
            pass
    if args.stop_file:
        def watch_stop_file():
            while not os.path.exists(args.stop_file):
                time.sleep(0.5)
            shutdown()
        threading.Thread(target=watch_stop_file, daemon=True).start()

    log("%s (%s) listening on %s:%d%s" %
        (agent.name, agent.driver.platform_name, host, args.port,
         " [dry-run]" if args.dry_run else ""))
    if warning:
        log(warning)
    log("health: http://%s:%d/health  websocket: ws://%s:%d/skydive"
        % (host, args.port, host, args.port))
    if config.paired:
        log("paired: clients authenticate with the saved token")
    else:
        code = config.pairing_code()
        log("not paired yet. Pairing code (valid %d min, single use): "
            "%s-%s" % (PAIRING_TTL_SECONDS // 60, code[:3], code[3:]))
        log("enter it in the client when adding this computer; "
            "do not share it elsewhere")
    log("local stop: Ctrl+C in this window, or close it")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        shutdown()
    finally:
        server.server_close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
