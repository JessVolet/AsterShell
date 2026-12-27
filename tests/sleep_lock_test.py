import asyncio
import importlib.util
import json
import os
from pathlib import Path
import socket
import struct
import unittest
from unittest.mock import AsyncMock, MagicMock, patch

spec = importlib.util.spec_from_file_location(
    "sleep_lock", Path(__file__).resolve().parents[1] / "quickshell/Services/sleep_lock.py")
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)


class SleepLockTests(unittest.IsolatedAsyncioTestCase):
    def test_locker_uses_shell_runtime(self):
        from unittest.mock import patch
        with patch.dict(os.environ, {"VSHELL_EXECUTABLE": "/opt/vshell"}):
            self.assertEqual(module.locker_command(),
                             ["/opt/vshell", "qs", "--path", str(module.LOCK_CONFIG)])

    def test_direct_qml_development_uses_quickshell(self):
        from unittest.mock import patch
        with patch.dict(os.environ, {}, clear=True):
            self.assertEqual(module.locker_command(),
                             ["quickshell", "--path", str(module.LOCK_CONFIG)])

    async def test_inhibitor_released_after_secure_confirmation(self):
        service = module.SleepLock("/unused")
        read_fd, write_fd = os.pipe()
        service.fd = write_fd
        service.launch = AsyncMock()
        task = asyncio.create_task(service.finish_sleep_prepare())
        await asyncio.sleep(0)
        os.fstat(write_fd)
        service.secure.set()
        await task
        self.assertIsNone(service.fd)
        with self.assertRaises(OSError):
            os.fstat(write_fd)
        os.close(read_fd)

    async def test_disabled_sleep_does_not_launch(self):
        service = module.SleepLock("/unused")
        service.launch = AsyncMock()
        service.prepare(True)
        service.prepare(False)
        await asyncio.sleep(0)
        service.launch.assert_not_awaited()

    async def test_sleep_timeout_releases_inhibitor_and_reports_failure(self):
        service = module.SleepLock("/unused")
        read_fd, write_fd = os.pipe()
        self.addCleanup(os.close, read_fd)
        service.fd = write_fd
        service.launch = AsyncMock()
        events = []
        service.emit = events.append
        wait_for = asyncio.wait_for

        async def short_wait(awaitable, timeout):
            return await wait_for(awaitable, timeout=0.01)

        with patch.object(module.asyncio, "wait_for", short_wait):
            await service.finish_sleep_prepare()
        service.launch.assert_awaited_once()
        self.assertIsNone(service.fd)
        self.assertEqual(events[0]["event"], "error")
        with self.assertRaises(OSError):
            os.fstat(write_fd)

    async def test_resume_rearms_inhibitor_without_relocking_secure_session(self):
        service = module.SleepLock("/unused")
        service.auto = True
        service.secure.set()
        service.launch = AsyncMock()
        service.sync_inhibitor = AsyncMock()
        service.prepare(False)
        await asyncio.sleep(0)
        service.sync_inhibitor.assert_awaited_once()
        service.launch.assert_not_awaited()

    async def test_socket_configuration_and_manual_lock(self):
        service = module.SleepLock("/unused")
        service.launch = AsyncMock()
        reader = asyncio.StreamReader()
        reader.feed_data(b'{"op":"configure","auto":false,"config":{"accent":"#abc"}}\n')
        reader.feed_data(b'{"op":"lock"}\n')
        reader.feed_eof()
        writer = MagicMock()
        writer.wait_closed = AsyncMock()
        writer.get_extra_info.return_value.getsockopt.return_value = struct.pack(
            "3i", os.getpid(), os.getuid(), os.getgid())
        await service.client(reader, writer)
        self.assertEqual(json.loads(writer.write.call_args_list[0].args[0])["event"], "availability")
        self.assertEqual(service.config["accent"], "#abc")
        service.launch.assert_awaited_once()

    async def test_process_exit_requires_authentication(self):
        service = module.SleepLock("/unused")
        events = []
        service.emit = events.append
        process = AsyncMock()
        service.locker = process
        await service.watch_locker(process)
        self.assertEqual(events[0]["event"], "error")
        self.assertFalse(any(event["event"] == "unlocked" for event in events))
        events.clear()
        service.locker = process
        service.authenticated = True
        await service.watch_locker(process)
        self.assertEqual(events, [{"event": "unlocked"}])


if __name__ == "__main__":
    unittest.main()
