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
            elif action == "run":
                for key in ("meta_l-r", "d", "shift-semicolon", "backslash", "r",
                            "u", "n", "dot", "c", "m", "d", "ret"):
                    reply = request(stream, "human-monitor-command",
                                    **{"command-line": f"sendkey {key}"})
                    if reply:
                        raise RuntimeError(reply)
                    time.sleep(0.65 if key == "meta_l-r" else 0.18)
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
    cli.add_argument("action", choices=("inspect", "screen", "run", "powerdown"))
    args = cli.parse_args()
    try:
        control(args.run, args.action)
    except (OSError, ValueError, RuntimeError) as error:
        cli.exit(1, f"FAIL {error}\n")
