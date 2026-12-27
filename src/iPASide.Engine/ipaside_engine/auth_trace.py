"""Shared bounded, best-effort authentication trace (no credential values)."""

from . import paths

TRACE_FILE = "gsa-trace.log"
TRACE_MAX_BYTES = 200_000


def append_trace_line(parts: list[str]) -> None:
    try:
        path = paths.data_dir() / TRACE_FILE
        if path.exists() and path.stat().st_size > TRACE_MAX_BYTES:
            tail = path.read_bytes()[-TRACE_MAX_BYTES // 2 :]
            path.write_bytes(tail[tail.find(b"\n") + 1 :])
        with path.open("a", encoding="utf-8") as handle:
            handle.write(" ".join(parts) + "\n")
    except Exception:  # noqa: BLE001 - diagnostics must never break sign-in
        return
