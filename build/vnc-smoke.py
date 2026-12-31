# platform: macOS-only -- the 10.9.5 guest includes Python 2.7
import os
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
        if os.path.exists(path):
            break
        time.sleep(0.1)
    client = socket.socket(socket.AF_UNIX)
    client.settimeout(5)
    client.connect(path)
    if client.makefile("rb").read(12) != b"RFB 003.008\n":
        raise RuntimeError("unexpected VNC greeting")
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
