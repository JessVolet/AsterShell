"""Own a logind delay inhibitor and start the separate Wayland lock process."""
import argparse
import asyncio
from contextlib import nullcontext
import json
import os
from pathlib import Path
import signal
import socket
import struct
import sys

LOCK_CONFIG = Path(__file__).resolve().parent / "secure-lock" / "shell.qml"
LOGIN = "org.freedesktop.login1"
LOGIN_PATH = "/org/freedesktop/login1"
MANAGER = LOGIN + ".Manager"


def locker_command():
    executable = os.environ.get("VSHELL_EXECUTABLE")
    if executable:
        return [executable, "qs", "--path", str(LOCK_CONFIG)]
    # Direct Quickshell launches remain available for QML development.
    return ["quickshell", "--path", str(LOCK_CONFIG)]


async def close_bus(bus):
    """Release dbus-next's socket and stream after its event-loop cleanup."""
    try:
        bus.disconnect()
        await asyncio.wait_for(asyncio.shield(bus.wait_for_disconnect()), timeout=1)
    except (OSError, RuntimeError, asyncio.TimeoutError):
        pass
    finally:
        # dbus-next disconnects with shutdown(), leaving these handles open.
        for name in ("_stream", "_sock"):
            handle = getattr(bus, name, None)
            if handle is not None:
                handle.close()


class SleepLock:
    def __init__(self, path):
        self.path = path
        self.auto = False
        self.sleeping = False
        self.bus = None
        self.fd = None
        self.secure = asyncio.Event()
        self.clients = set()
        self.locker = None
        self.authenticated = False
        self.config = {}
        self.inhibit_lock = asyncio.Lock()
        self.launch_lock = asyncio.Lock()
        self.bus_ready = False
        self.sleep_task = None

    def emit(self, event):
        data = (json.dumps(event) + "\n").encode()
        for writer in tuple(self.clients):
            try:
                writer.write(data)
            except (OSError, RuntimeError):
                self.clients.discard(writer)

    def report(self, message):
        self.emit({"event": "error", "message": message})

    def close_fd(self):
        if self.fd is not None:
            os.close(self.fd)
            self.fd = None

    async def sync_inhibitor(self):
        async with self.inhibit_lock:
            if not self.auto or not self.bus_ready or self.sleeping:
                self.close_fd()
                return
            if self.fd is not None:
                return
            from dbus_next import Message, MessageType
            try:
                reply = await self.bus.call(Message(destination=LOGIN, path=LOGIN_PATH,
                    interface=MANAGER, member="Inhibit", signature="ssss",
                    body=["sleep", "V-Shell", "Bloquear la sesión antes de suspender", "delay"]))
                if reply.message_type == MessageType.ERROR or not reply.unix_fds:
                    raise RuntimeError("logind rechazó el inhibidor")
                fd = reply.unix_fds[reply.body[0]]
                if not self.auto or self.sleeping:
                    os.close(fd)
                else:
                    self.fd = fd
                    self.emit({"event": "availability", "available": True, "inhibited": True})
            except Exception as error:
                self.emit({"event": "availability", "available": False, "inhibited": False})
                self.report(str(error))

    async def launch(self):
        async with self.launch_lock:
            if self.locker and self.locker.returncode is None:
                return
            self.secure.clear()
            self.authenticated = False
            env = dict(os.environ, V_SHELL_LOCK_SOCKET=self.path,
                       V_SHELL_LOCK_CONFIG=json.dumps(self.config))
            try:
                debug_path = os.environ.get("ASTER_LOCK_DEBUG_LOG")
                output = open(debug_path, "ab") if debug_path else nullcontext(asyncio.subprocess.DEVNULL)
                with output as stream:
                    self.locker = await asyncio.create_subprocess_exec(
                        *locker_command(), env=env, start_new_session=True,
                        stdout=stream, stderr=stream if debug_path else None)
            except OSError:
                self.report("No se pudo iniciar el bloqueo de Quickshell.")
                return
            asyncio.create_task(self.watch_locker(self.locker))

    async def watch_locker(self, process):
        await process.wait()
        if self.locker is process:
            self.secure.clear()
            self.locker = None
            if self.authenticated:
                self.emit({"event": "unlocked"})
            else:
                self.report("El proceso de bloqueo terminó sin autenticar. La sesión puede seguir bloqueada.")

    async def finish_sleep_prepare(self):
        try:
            await self.launch()
            await asyncio.wait_for(self.secure.wait(), timeout=4)
        except asyncio.TimeoutError:
            self.report("Wayland no confirmó el bloqueo antes de suspender.")
        finally:
            self.close_fd()

    def prepare(self, sleeping):
        self.sleeping = sleeping
        if not self.auto:
            return
        if sleeping:
            if self.sleep_task:
                self.sleep_task.cancel()
            self.sleep_task = asyncio.create_task(self.finish_sleep_prepare())
        else:
            if self.sleep_task:
                self.sleep_task.cancel()
            asyncio.create_task(self.sync_inhibitor())
            if not self.secure.is_set():
                asyncio.create_task(self.launch())

    async def login_bus(self):
        try:
            from dbus_next import BusType, Message, MessageType
            from dbus_next.aio import MessageBus
        except ImportError:
            if self.auto:
                self.report("El bloqueo al suspender requiere python-dbus-next.")
            return
        reported_error = None
        while True:
            try:
                self.bus = await MessageBus(bus_type=BusType.SYSTEM, negotiate_unix_fd=True).connect()
                def handler(msg):
                    if (msg.message_type == MessageType.SIGNAL and msg.path == LOGIN_PATH
                            and msg.interface == MANAGER and msg.member == "PrepareForSleep"):
                        self.prepare(bool(msg.body[0]))
                self.bus.add_message_handler(handler)
                match = ("type='signal',sender='org.freedesktop.login1',"
                         "path='/org/freedesktop/login1',interface='org.freedesktop.login1.Manager',"
                         "member='PrepareForSleep'")
                reply = await self.bus.call(Message(destination="org.freedesktop.DBus",
                    path="/org/freedesktop/DBus", interface="org.freedesktop.DBus",
                    member="AddMatch", signature="s", body=[match]))
                if reply.message_type == MessageType.ERROR:
                    raise RuntimeError("No se pudo suscribir a logind")
                self.bus_ready = True
                reported_error = None
                self.emit({"event": "availability", "available": True, "inhibited": False})
                await self.sync_inhibitor()
                await asyncio.shield(self.bus.wait_for_disconnect())
            except Exception as error:
                message = "logind no disponible: " + str(error)
                if self.auto and message != reported_error:
                    self.report(message)
                    reported_error = message
            finally:
                self.bus_ready = False
                self.close_fd()
                self.emit({"event": "availability", "available": False, "inhibited": False})
                if self.bus:
                    await close_bus(self.bus)
                    self.bus = None
            await asyncio.sleep(5)

    async def client(self, reader, writer):
        peer = writer.get_extra_info("socket")
        if not peer or struct.unpack("3i", peer.getsockopt(socket.SOL_SOCKET, socket.SO_PEERCRED, 12))[1] != os.getuid():
            writer.close()
            return
        self.clients.add(writer)
        writer.write((json.dumps({"event": "availability", "available": self.bus_ready,
                                  "inhibited": self.fd is not None}) + "\n").encode())
        try:
            while line := await reader.readline():
                try:
                    msg = json.loads(line)
                    op = msg.get("op")
                    if op == "configure":
                        config = msg.get("config", {})
                        if isinstance(config, dict):
                            self.config = config
                        self.auto = msg.get("auto") is True
                        await self.sync_inhibitor()
                    elif op == "lock":
                        await self.launch()
                    elif op == "secure" and self.locker and self.locker.returncode is None:
                        self.secure.set()
                        self.emit({"event": "locked"})
                    elif op == "authenticated" and self.locker and self.secure.is_set():
                        self.authenticated = True
                except (ValueError, TypeError, AttributeError):
                    continue
        finally:
            self.clients.discard(writer)
            writer.close()
            await writer.wait_closed()

    async def run(self):
        # Never unlink an existing socket owned by another instance.
        server = await asyncio.start_unix_server(self.client, path=self.path, limit=16384)
        os.chmod(self.path, 0o600)
        task = asyncio.create_task(self.login_bus())
        try:
            async with server:
                await server.serve_forever()
        finally:
            task.cancel()
            await asyncio.gather(task, return_exceptions=True)
            self.close_fd()
            Path(self.path).unlink(missing_ok=True)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--socket", required=True)
    args = parser.parse_args()
    try:
        asyncio.run(SleepLock(args.socket).run())
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
