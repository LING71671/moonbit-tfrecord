"""Exercise the public CLI against a separate bitwise TFRecord implementation."""
import json
import struct
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PROGRAM = ROOT / "_build/wasm/release/build/cmd/main/main.wasm"


def cli(*args, code=0):
    result = subprocess.run(
        ["moonrun", str(PROGRAM), "--", *map(str, args)],
        text=True, encoding="utf-8", capture_output=True, cwd=ROOT, timeout=30,
    )
    assert result.returncode == code, (args, result.returncode, result.stdout, result.stderr)
    return result.stdout if not code else result.stderr


def checksum(data):
    state = 0xFFFFFFFF
    for byte in data:
        state ^= byte
        for _ in range(8):
            state = (state >> 1) ^ (0x82F63B78 if state & 1 else 0)
    crc = state ^ 0xFFFFFFFF
    masked = (((crc >> 15) | (crc << 17)) + 0xA282EAD8) & 0xFFFFFFFF
    return struct.pack("<I", masked)


def header(size):
    length = struct.pack("<Q", size)
    return length + checksum(length)


def frame(payload):
    return header(len(payload)) + payload + checksum(payload)


def check_files(root):
    assert "verify FILE" in cli("--help")
    assert "OK 5 records" in cli("verify", ROOT / "examples/labels.tfrecord")
    source = root / "input.tfrecord"
    payloads = [b"", b"abc", bytes(range(256)), b"\0" * 65537, b"end"]
    records = [frame(p) for p in payloads]
    source.write_bytes(b"".join(records))
    assert "OK 5 records" in cli("verify", source)
    assert json.loads(cli("stats", source)) == {
        "records": 5, "file_bytes": source.stat().st_size, "empty_records": 1,
        "payload_bytes": sum(map(len, payloads)), "min_bytes": 0, "max_bytes": 65537,
    }
    empty = root / "empty"
    empty.write_bytes(b"")
    assert json.loads(cli("stats", empty))["min_bytes"] is None
    idx = root / "input.tfindex"
    cli("index", source, idx)
    offsets = [tuple(map(int, row.split())) for row in idx.read_text().splitlines()]
    with source.open("rb") as stream:
        assert len(offsets) == len(records)
        for (offset, length), expected in zip(offsets, records):
            stream.seek(offset)
            assert stream.read(length) == expected
    paths = []
    for index, expected in enumerate(payloads, 1):
        output = root / f"raw {index}"
        cli("extract", source, index, output)
        assert output.read_bytes() == expected
        paths.append(output)
    rebuilt = root / "rebuilt"
    cli("pack", rebuilt, *paths)
    assert rebuilt.read_bytes() == source.read_bytes()
    destination = root / "parts"
    cli("shard", source, 2, destination)
    parts = sorted(destination.glob("*.tfrecord"))
    assert [json.loads(cli("stats", p))["records"] for p in parts] == [2, 2, 1]
    joined = root / "joined"
    cli("merge", joined, *parts)
    assert joined.read_bytes() == source.read_bytes()
    cli("shard", source, 1, destination, code=1)
    cli("pack", joined, empty, code=1)
    assert joined.read_bytes() == source.read_bytes()
    assert b"".join(p.read_bytes() for p in parts) == source.read_bytes()
    cli("shard", source, 0, root / "invalid", code=1)
    cli("extract", source, 6, root / "missing", code=1)
    assert not (root / "missing").exists()
    cli("bad-command", code=2)


def check_damage(root):
    valid = frame(b"one")
    broken = root / "broken.tfrecord"
    for suffix, message in [
        (b"\0", "header"),
        (b"\0" * 12, "length CRC32C"),
        (header(2**40), "limit"),
        (header(8) + b"ab", "payload"),
        (frame(b"xyz")[:-1], "checksum"),
        (frame(b"xyz")[:-4] + b"\0" * 4, "payload CRC32C"),
    ]:
        broken.write_bytes(valid + suffix)
        error = cli("verify", broken, code=1)
        assert "record 2 at byte 19" in error and message in error, error
    for command, args in [("index", [broken, root / "failed"]),
                          ("shard", [broken, 1, root / "failed"]),
                          ("merge", [root / "failed", broken]),
                          ("pack", [root / "failed", broken, root / "absent"])]:
        cli(command, *args, code=1)
        assert not (root / "failed").exists(), command


if __name__ == "__main__":
    with tempfile.TemporaryDirectory(dir=ROOT / "_build") as directory:
        check_files(Path(directory))
        check_damage(Path(directory))
    print("CLI round trips, diagnostics and rollback checks passed.")
