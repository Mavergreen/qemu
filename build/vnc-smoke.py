# platform: macOS-only -- the 10.9.5 guest includes Python 2.7
import errno
import os
import struct
import socket
import subprocess
import sys
import time

path = os.path.join(sys.argv[2], "vnc")
vm = subprocess.Popen([sys.argv[1], "-accel", "tcg", "-S", "-display", "none",
                       "-monitor", "stdio", "-vnc", "unix:" + path,
                       "-netdev", "user,id=n0", "-device", "e1000,netdev=n0",
                       "-virtfs", "local,path=" + sys.argv[2] +
                       ",mount_tag=probe,security_model=none,readonly=on"],
                      stdin=subprocess.PIPE)
try:
    for attempt in range(150):
        if vm.poll() is not None:
            raise RuntimeError("QEMU exited during startup")
        client = socket.socket(socket.AF_UNIX)
        client.settimeout(5)
        try:
            client.connect(path)
            break
        except socket.error as exc:
            client.close()
            if exc.errno not in (errno.ENOENT, errno.ECONNREFUSED):
                raise
            time.sleep(0.1)
    else:
        raise RuntimeError("VNC listener timed out")
    stream = client.makefile("rb")

    def read(size):
        data = stream.read(size)
        if len(data) != size:
            raise RuntimeError("short VNC response")
        return data

    greeting = read(12)
    if greeting != b"RFB 003.008\n":
        raise RuntimeError("unexpected VNC greeting")
    client.sendall(greeting)
    if b"\x01" not in read(ord(read(1))):
        raise RuntimeError("missing VNC security type None")
    client.sendall(b"\x01")
    if read(4) != b"\0" * 4:
        raise RuntimeError("VNC negotiation failed")
    client.sendall(b"\x01")
    width, height = struct.unpack(">HH", read(24)[:4])
    if not width or not height:
        raise RuntimeError("empty VNC display")
    stream.close()
    client.close()
    vm.stdin.write(b"quit\n")
    vm.stdin.close()
    for attempt in range(100):
        if vm.poll() is not None:
            break
        time.sleep(0.1)
    if vm.poll() != 0:
        raise RuntimeError("QEMU did not shut down cleanly")
finally:
    if vm.poll() is None:
        vm.kill()
        vm.wait()
