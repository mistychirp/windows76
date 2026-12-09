"""Control a disposable Windows76 guest through its local QMP socket."""
import argparse
import json
from pathlib import Path
import socket
import time


def request(stream, command, **arguments):
    stream.write(json.dumps({"execute": command, "arguments": arguments}).encode() + b"\n")
    stream.flush()
    for line in stream:
        reply = json.loads(line)
        if "error" in reply:
            raise RuntimeError(reply["error"])
        if "return" in reply:
            return reply["return"]
    raise RuntimeError("QMP disconnected")


def send_keys(stream, keys):
    for key, delay in keys:
        reply = request(stream, "human-monitor-command", **{"command-line": f"sendkey {key}"})
        if reply:
            raise RuntimeError(reply)
        time.sleep(delay)


def control(run, action):
    with socket.socket(socket.AF_UNIX) as sock:
        sock.settimeout(30)
        sock.connect(str(run / "qmp.sock"))
        with sock.makefile("rwb") as stream:
            print(stream.readline().decode().strip())
            request(stream, "qmp_capabilities")
            if action == "inspect":
                print(json.dumps(request(stream, "query-kvm")))
                print(json.dumps(request(stream, "query-block")))
                print(json.dumps(request(stream, "human-monitor-command",
                                         **{"command-line": "info network"})))
            elif action == "screen":
                request(stream, "screendump", filename=str(run.resolve() / "screen.ppm"))
            elif action == "admin-prompt":
                send_keys(stream, (("meta_l", 0.7), ("c", 0.18), ("m", 0.18), ("d", 0.7),
                                   ("ctrl-shift-ret", 2)))
            elif action == "confirm-admin":
                send_keys(stream, (("alt-y", 1.5),))
            elif action in ("run", "run-admin"):
                if action == "run":
                    send_keys(stream, (("meta_l-r", 0.65),))
                send_keys(stream, ((key, 0.18) for key in
                                   ("d", "shift-semicolon", "backslash", "r", "u", "n",
                                    "dot", "c", "m", "d", "ret")))
            else:
                request(stream, "system_powerdown")
                for line in stream:
                    event = json.loads(line)
                    if event.get("event") == "SHUTDOWN":
                        print(json.dumps(event))
                        return
                raise RuntimeError("QMP disconnected without a SHUTDOWN event")


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("run", type=Path, help="directory containing the local qmp.sock")
    cli.add_argument("action", choices=("inspect", "screen", "run", "powerdown",
                                        "admin-prompt", "confirm-admin", "run-admin"))
    args = cli.parse_args()
    try:
        control(args.run, args.action)
    except (OSError, ValueError, RuntimeError) as error:
        cli.exit(1, f"FAIL {error}\n")
