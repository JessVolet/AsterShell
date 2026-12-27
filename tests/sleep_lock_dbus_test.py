"""Exercise logind sleep signals and inhibitor FDs on a private D-Bus."""
import asyncio
import importlib.util
import os
from pathlib import Path
import shutil
import subprocess
import unittest
from unittest.mock import AsyncMock, patch

spec = importlib.util.spec_from_file_location(
    "sleep_lock", Path(__file__).resolve().parents[1] / "quickshell/Services/sleep_lock.py")
sleep_lock = importlib.util.module_from_spec(spec)
spec.loader.exec_module(sleep_lock)
HAS_DBUS = importlib.util.find_spec("dbus_next") is not None and shutil.which("dbus-daemon")


@unittest.skipUnless(HAS_DBUS, "requiere dbus-next y dbus-daemon")
class PrivateLogindTest(unittest.IsolatedAsyncioTestCase):
    async def test_sleep_inhibitor_and_resume(self):
        from dbus_next import Message, MessageType
        from dbus_next.aio import MessageBus

        daemon = subprocess.Popen(["dbus-daemon", "--session", "--nofork", "--print-address=1"],
                                  stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        self.addCleanup(daemon.stdout.close)
        self.addCleanup(daemon.stderr.close)
        self.addCleanup(daemon.wait)
        self.addCleanup(daemon.terminate)
        address = daemon.stdout.readline().strip()
        if not address:
            error = daemon.stderr.read()
            if "Operation not permitted" in error or "Permission denied" in error:
                self.skipTest("El entorno no permite crear un D-Bus privado.")
            self.fail("No se pudo iniciar D-Bus: " + error)
        bus = await MessageBus(bus_address=address, negotiate_unix_fd=True).connect()
        self.addAsyncCleanup(sleep_lock.close_bus, bus)
        await bus.request_name(sleep_lock.LOGIN)
        pipes = []
        requests = []

        def handle(message):
            if (message.message_type == MessageType.METHOD_CALL and
                    message.path == sleep_lock.LOGIN_PATH and
                    message.interface == sleep_lock.MANAGER and message.member == "Inhibit"):
                requests.append(message.body)
                pair = os.pipe()
                pipes.extend(pair)
                return Message.new_method_return(message, signature="h", body=[0], unix_fds=[pair[1]])

        bus.add_message_handler(handle)
        service = sleep_lock.SleepLock("/unused")
        service.auto = True
        service.launch = AsyncMock()
        events = []
        service.emit = events.append

        async def wait_for(predicate):
            async with asyncio.timeout(5):
                while not predicate():
                    await asyncio.sleep(0.01)

        async def signal(sleeping):
            await bus.send(Message.new_signal(sleep_lock.LOGIN_PATH, sleep_lock.MANAGER,
                                              "PrepareForSleep", "b", [sleeping]))

        with patch.dict(os.environ, {"DBUS_SYSTEM_BUS_ADDRESS": address}):
            task = asyncio.create_task(service.login_bus())
            try:
                await wait_for(lambda: service.fd is not None)
                self.assertEqual(requests[0][0], "sleep")
                self.assertEqual(requests[0][3], "delay")
                inhibitor = service.fd
                await signal(True)
                await wait_for(lambda: service.launch.await_count == 1)
                os.fstat(inhibitor)
                service.secure.set()
                await wait_for(lambda: service.fd is None)
                with self.assertRaises(OSError):
                    os.fstat(inhibitor)
                await signal(False)
                await wait_for(lambda: service.fd is not None)
                self.assertEqual(len(requests), 2)
                self.assertEqual(service.launch.await_count, 1)
                self.assertTrue(any(e.get("inhibited") for e in events))
            finally:
                task.cancel()
                await asyncio.gather(task, return_exceptions=True)
                if service.sleep_task:
                    await asyncio.gather(service.sleep_task, return_exceptions=True)
                service.close_fd()
                for fd in pipes:
                    os.close(fd)


if __name__ == "__main__":
    unittest.main()
