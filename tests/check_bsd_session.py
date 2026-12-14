#!/usr/bin/env python3
"""Verify the installed BSD client against a private SSH listener in the CI VM."""
import os
from pathlib import Path
import platform
import pwd
import shlex
import socket
import subprocess
import sys
import tempfile
import time


def main(client, expected):
    with tempfile.TemporaryDirectory() as temp:
        root = Path(temp)
        for key in ('identity', 'host'):
            subprocess.run(['ssh-keygen', '-q', '-t', 'ed25519', '-N', '', '-f', root / key], check=True)
        with socket.socket() as sock:
            sock.bind(('127.0.0.1', 0))
            port = sock.getsockname()[1]
        host_key = (root / 'host.pub').read_text().split()
        (root / 'known_hosts').write_text(f'[127.0.0.1]:{port} {host_key[0]} {host_key[1]}\n')
        (root / 'session').write_text(f'export HOME={shlex.quote(temp)}\n'
                                      'export PATH="$HOME:$PATH:/usr/local/bin:/usr/X11R6/bin"\n'
                                      'exec /bin/sh -c "$SSH_ORIGINAL_COMMAND"\n')
        manager = root / 'check-display'
        manager.write_text('#!/bin/sh\nxdpyinfo > "$HOME/display-info"\n')
        manager.chmod(0o700)
        config = root / 'sshd_config'
        config.write_text(f'ListenAddress 127.0.0.1\nPort {port}\nHostKey {root}/host\n'
                          f'PidFile {root}/pid\nAuthorizedKeysFile {root}/identity.pub\n'
                          f'ForceCommand /bin/sh {root}/session\nAuthenticationMethods publickey\n'
                          'PermitRootLogin prohibit-password\nPasswordAuthentication no\nStrictModes no\n')
        with (root / 'sshd.log').open('wb') as log:
            daemon = subprocess.Popen(['/usr/sbin/sshd', '-D', '-e', '-f', config], stderr=log)
            try:
                for _ in range(100):
                    if (root / 'pid').exists():
                        break
                    if daemon.poll() is not None:
                        raise RuntimeError((root / 'sshd.log').read_text())
                    time.sleep(.05)
                user = pwd.getpwuid(os.getuid()).pw_name
                command = [client, f'{user}@127.0.0.1', '--port', str(port),
                           '--identity', root / 'identity', '--known-hosts', root / 'known_hosts',
                           '--xsixel', '--window-manager', manager.name]
                subprocess.run(command, env={**os.environ, 'SDL_VIDEO_DRIVER': 'dummy'},
                               check=True, timeout=60)
                assert 'dimensions:' in (root / 'display-info').read_text()
                installed = root / '.local/lib/sixel-desktop/Xsixel'
                assert installed.read_bytes() == expected.read_bytes()
                print(f'{platform.system()} SSH upload matched the archive and opened an X display')
            except Exception:
                print((root / 'sshd.log').read_text(), file=sys.stderr)
                raise
            finally:
                daemon.terminate()
                daemon.wait(timeout=10)


if __name__ == '__main__':
    main(Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve())
