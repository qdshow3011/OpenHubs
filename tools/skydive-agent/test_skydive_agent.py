#!/usr/bin/env python3
"""Unit + smoke tests: python3 -m unittest -v (stdlib only)."""

import base64
import json
import os
import socket
import struct
import tempfile
import threading
import unittest
import urllib.request

import skydive_agent as sa


class FakeDriver(sa.PlatformDriver):
    def __init__(self):
        super().__init__(system="Linux")
        self.calls = []

    def screen_extent(self):
        return (1920, 1080)

    def permissions(self):
        return {"screen": True, "control": True}

    def screenshot_png(self):
        self.calls.append(("screenshot",))
        return b"\x89PNG-fake"

    def click(self, x, y, double=False):
        self.calls.append(("click", x, y, double))

    def type_text(self, text):
        self.calls.append(("type", text))

    def key(self, key):
        self.calls.append(("key", key))

    def scroll(self, up, amount=3):
        self.calls.append(("scroll", up, amount))

    def open_app(self, app):
        self.calls.append(("open_app", app))


def make_agent(tmp, dry_run=False):
    config = sa.AgentConfig(os.path.join(tmp, "config.json"))
    driver = FakeDriver()
    return sa.Agent(config, driver, name="test-pc", dry_run=dry_run), driver


def authed_session(agent):
    token, error = agent.config.try_pair(agent.config.pairing_code())
    assert error is None
    session = {"id": "s1", "nonce": "nonce-1", "authed": False}
    reply = agent.handle(session, {
        "kind": "hello",
        "token_proof": sa.token_proof(token, "nonce-1")})
    assert reply["kind"] == "ready", reply
    return session, token


class PureFunctionTest(unittest.TestCase):
    def test_pixel_matches_client(self):
        self.assertEqual(sa.pixel(0, 1920), 0)
        self.assertEqual(sa.pixel(500, 1920), 960)
        self.assertEqual(sa.pixel(1000, 1920), 1919)
        self.assertEqual(sa.pixel(1500, 1920), 1919)
        self.assertEqual(sa.pixel(500, 0), 500)

    def test_effective_type_recovers_confirm_needed(self):
        self.assertEqual(sa.effective_type(
            {"type": "confirm_needed", "x": 1, "y": 2}), "click")
        self.assertEqual(sa.effective_type(
            {"type": "confirm_needed", "app": "Mail"}), "open_app")
        self.assertEqual(sa.effective_type(
            {"type": "confirm_needed", "text": "hi"}), "type")
        self.assertEqual(sa.effective_type({"type": "wait"}), "wait")

    def test_safety_lists(self):
        self.assertTrue(sa.is_forbidden("帮我绕过验证码"))
        self.assertFalse(sa.is_forbidden("打开浏览器"))
        self.assertTrue(sa.is_high_risk({"risk": "high"}, "click"))
        self.assertTrue(sa.is_high_risk({}, "点击付款按钮"))
        self.assertFalse(sa.is_high_risk({}, "滚动页面"))

    def test_ws_frame_round_trip(self):
        for payload in (b"hi", b"x" * 200, b"y" * 70000):
            frame = sa.encode_frame(payload)
            fin, opcode, masked, length, used = \
                sa.decode_frame_header(frame)
            self.assertTrue(fin)
            self.assertEqual(opcode, 1)
            self.assertFalse(masked)
            self.assertEqual(length, len(payload))
            self.assertEqual(frame[used:], payload)
        self.assertEqual(
            sa.unmask(b"\x01\x02\x03\x04\x05", b"\x10\x20\x30\x40"),
            bytes([0x11, 0x22, 0x33, 0x44, 0x15]))

    def test_bind_host_refuses_public(self):
        self.assertIsNone(sa.check_bind_host("127.0.0.1"))
        self.assertIsNone(sa.check_bind_host("192.168.1.20"))
        self.assertIsNotNone(sa.check_bind_host("0.0.0.0"))
        with self.assertRaises(SystemExit):
            sa.check_bind_host("8.8.8.8")


class PairingTest(unittest.TestCase):
    def test_pairing_single_use_and_token_file_private(self):
        with tempfile.TemporaryDirectory() as tmp:
            agent, _ = make_agent(tmp)
            code = agent.config.pairing_code()
            token, error = agent.config.try_pair(
                "%s-%s" % (code[:3], code[3:]))
            self.assertIsNone(error)
            self.assertTrue(token)
            again, error = agent.config.try_pair(code)
            self.assertIsNone(again)
            self.assertIn("already_paired", error)
            mode = os.stat(agent.config.path).st_mode & 0o777
            self.assertEqual(mode, 0o600)
            reloaded = sa.AgentConfig(agent.config.path)
            self.assertTrue(reloaded.verify_proof(
                "n", sa.token_proof(token, "n")))
            self.assertFalse(reloaded.verify_proof("n", "deadbeef"))

    def test_pairing_attempts_invalidate_code(self):
        with tempfile.TemporaryDirectory() as tmp:
            agent, _ = make_agent(tmp)
            code = agent.config.pairing_code()
            wrong = "000000" if code != "000000" else "111111"
            for _ in range(sa.PAIRING_MAX_ATTEMPTS):
                _, error = agent.config.try_pair(wrong)
                self.assertIn("pairing_failed", error)
            self.assertNotEqual(agent.config.pairing_code(), code)


class ActionTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.agent, self.driver = make_agent(self.tmp.name)
        self.session, _ = authed_session(self.agent)

    def tearDown(self):
        self.tmp.cleanup()

    def act(self, action):
        return self.agent.handle(
            self.session, {"kind": "action", "action": action})

    def test_ready_shape(self):
        reply = self.agent.ready_message()
        self.assertEqual(reply["screen"], {"width": 1920, "height": 1080})
        self.assertEqual(reply["permissions"],
                         {"screen": True, "control": True})
        self.assertEqual(reply["platform"], "linux")

    def test_unauthenticated_action_rejected(self):
        reply = self.agent.handle(
            {"id": "x", "nonce": "n", "authed": False},
            {"kind": "action", "action": {"type": "wait", "seconds": 0}})
        self.assertFalse(reply["ok"])

    def test_wait_and_done(self):
        self.assertTrue(self.act({"type": "wait", "seconds": 0})["ok"])
        self.assertTrue(self.act({"type": "done"})["ok"])

    def test_click_converts_normalized_coords(self):
        reply = self.act({"type": "click", "x": 500, "y": 1000})
        self.assertTrue(reply["ok"], reply)
        self.assertEqual(self.driver.calls[-1], ("click", 960, 1079, False))
        reply = self.act({"type": "double_click", "x": 0, "y": 0,
                          "coordinate_space": "pixel"})
        self.assertTrue(reply["ok"])
        self.assertEqual(self.driver.calls[-1], ("click", 0, 0, True))
        self.assertFalse(self.act({"type": "click", "x": 1001,
                                   "y": 0})["ok"])

    def test_type_key_scroll_open_app(self):
        self.assertTrue(self.act({"type": "type", "text": "hello"})["ok"])
        # server puts the key in text; client/agent accept both fields
        self.assertTrue(self.act({"type": "key", "text": "enter"})["ok"])
        self.assertTrue(self.act({"type": "scroll",
                                  "text": "up"})["ok"])
        self.assertTrue(self.act({"type": "open_app",
                                  "app": "firefox"})["ok"])
        self.assertEqual([c[0] for c in self.driver.calls],
                         ["type", "key", "scroll", "open_app"])
        self.assertFalse(self.act({"type": "open_app",
                                   "app": "a; rm -rf /"})["ok"])
        self.assertFalse(self.act({"type": "bogus"})["ok"])

    def test_forbidden_refused_even_when_confirmed(self):
        reply = self.act({"type": "type", "text": "x",
                          "reason": "绕过验证码", "confirmed": True})
        self.assertFalse(reply["ok"])
        self.assertEqual(reply["code"], "forbidden")
        self.assertEqual(self.driver.calls, [])

    def test_high_risk_needs_confirmation_no_waiver(self):
        action = {"type": "click", "x": 10, "y": 10,
                  "reason": "点击付款", "risk": "high"}
        reply = self.act(action)
        self.assertFalse(reply["ok"])
        self.assertEqual(reply["code"], "confirm_required")
        reply = self.act({**action, "auto_confirm": True})
        self.assertFalse(reply["ok"])
        self.assertEqual(reply["code"], "confirm_waiver_rejected")
        reply = self.act({**action, "confirmed": True})
        self.assertTrue(reply["ok"], reply)

    def test_confirm_needed_recovered_and_gated(self):
        reply = self.act({"type": "confirm_needed", "x": 500, "y": 500})
        self.assertEqual(reply["code"], "confirm_required")
        reply = self.act({"type": "confirm_needed", "x": 500, "y": 500,
                          "confirmed": True})
        self.assertTrue(reply["ok"])
        self.assertEqual(self.driver.calls[-1][0], "click")

    def test_dry_run_validates_without_executing(self):
        reply = self.act({"type": "click", "x": 1, "y": 1,
                          "dry_run": True})
        self.assertTrue(reply["ok"])
        self.assertTrue(reply["dry_run"])
        self.assertEqual(self.driver.calls, [])

    def test_dry_run_click_without_screen_extent(self):
        self.driver.screen_extent = lambda: (0, 0)
        reply = self.act({"type": "click", "x": 500, "y": 500,
                          "dry_run": True})
        self.assertTrue(reply["ok"], reply)
        self.assertFalse(self.act({"type": "click", "x": 500,
                                   "y": 500})["ok"])

    def test_screenshot_and_stop(self):
        reply = self.agent.handle(self.session, {"kind": "screenshot"})
        self.assertEqual(base64.b64decode(reply["png_base64"]),
                         b"\x89PNG-fake")
        reply = self.agent.handle(self.session, {"kind": "stop"})
        self.assertEqual(reply, {"kind": "stopped"})
        self.assertFalse(self.act({"type": "wait", "seconds": 0})["ok"])


class WsClient:
    """Minimal masked-frame WebSocket client for the smoke test."""

    def __init__(self, port):
        self.sock = socket.create_connection(("127.0.0.1", port), timeout=5)
        key = base64.b64encode(os.urandom(16)).decode()
        self.sock.sendall((
            "GET /skydive HTTP/1.1\r\nHost: 127.0.0.1\r\n"
            "Upgrade: websocket\r\nConnection: Upgrade\r\n"
            "Sec-WebSocket-Key: %s\r\nSec-WebSocket-Version: 13\r\n\r\n"
            % key).encode())
        data = b""
        while b"\r\n\r\n" not in data:
            data += self.sock.recv(4096)
        assert b"101" in data.split(b"\r\n", 1)[0], data
        self._buf = data.split(b"\r\n\r\n", 1)[1]

    def send(self, obj):
        payload = json.dumps(obj).encode()
        mask = os.urandom(4)
        header = bytearray([0x81])
        if len(payload) < 126:
            header.append(0x80 | len(payload))
        else:
            header.append(0x80 | 126)
            header += struct.pack(">H", len(payload))
        masked = bytes(b ^ mask[i % 4] for i, b in enumerate(payload))
        self.sock.sendall(bytes(header) + mask + masked)

    def recv(self):
        head = self._exact(2)
        length = head[1] & 0x7F
        if length == 126:
            length = struct.unpack(">H", self._exact(2))[0]
        elif length == 127:
            length = struct.unpack(">Q", self._exact(8))[0]
        return json.loads(self._exact(length).decode())

    def _exact(self, count):
        while len(self._buf) < count:
            chunk = self.sock.recv(65536)
            assert chunk, "server closed"
            self._buf += chunk
        data, self._buf = self._buf[:count], self._buf[count:]
        return data

    def close(self):
        self.sock.close()


class ServerSmokeTest(unittest.TestCase):
    def test_health_pair_hello_action_stop_over_websocket(self):
        with tempfile.TemporaryDirectory() as tmp:
            agent, driver = make_agent(tmp)
            server = sa.AgentServer(("127.0.0.1", 0), agent)
            port = server.server_address[1]
            thread = threading.Thread(target=server.serve_forever,
                                      daemon=True)
            thread.start()
            try:
                with urllib.request.urlopen(
                        "http://127.0.0.1:%d/health" % port,
                        timeout=5) as resp:
                    health = json.loads(resp.read().decode())
                self.assertTrue(health["ok"])
                self.assertFalse(health["paired"])

                client = WsClient(port)
                challenge = client.recv()
                self.assertEqual(challenge["kind"], "challenge")
                self.assertFalse(challenge["paired"])

                # action before auth is refused
                client.send({"kind": "action",
                             "action": {"type": "wait", "seconds": 0}})
                self.assertFalse(client.recv()["ok"])

                client.send({"kind": "pair",
                             "code": agent.config.pairing_code()})
                paired = client.recv()
                self.assertEqual(paired["kind"], "paired")
                token = paired["token"]

                client.send({"kind": "hello", "token_proof":
                             sa.token_proof(token, challenge["nonce"])})
                ready = client.recv()
                self.assertEqual(ready["kind"], "ready")
                self.assertEqual(ready["screen"]["width"], 1920)

                client.send({"kind": "action",
                             "action": {"type": "wait", "seconds": 0}})
                self.assertTrue(client.recv()["ok"])
                client.send({"kind": "action",
                             "action": {"type": "click", "x": 500,
                                        "y": 500}})
                self.assertTrue(client.recv()["ok"])
                self.assertIn(("click", 960, 540, False), driver.calls)
                client.send({"kind": "screenshot"})
                shot = client.recv()
                self.assertEqual(shot["kind"], "screenshot")
                client.send({"kind": "stop"})
                self.assertEqual(client.recv(), {"kind": "stopped"})
                client.close()

                # wrong proof on a fresh connection is refused
                client = WsClient(port)
                challenge = client.recv()
                client.send({"kind": "hello", "token_proof": "00" * 32})
                self.assertEqual(client.recv()["kind"], "error")
                client.close()
            finally:
                server.shutdown()
                server.server_close()


if __name__ == "__main__":
    unittest.main()
