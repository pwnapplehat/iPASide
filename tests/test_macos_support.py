"""Tests for macOS-specific engine behavior (paths, apple_support, doctor)."""

from __future__ import annotations

import sys
from pathlib import Path

from ipaside_engine import apple_support, doctor, paths


def test_data_dir_uses_library_application_support_on_macos(monkeypatch, tmp_path: Path):
    monkeypatch.delenv("LOCALAPPDATA", raising=False)
    monkeypatch.setattr(sys, "platform", "darwin")
    monkeypatch.setattr(Path, "home", lambda: tmp_path)

    result = paths.data_dir()
    expected = tmp_path / "Library" / "Application Support" / "iPASide"
    assert result == expected
    assert result.is_dir()


def test_data_dir_honours_localappdata_override_even_on_macos(monkeypatch, tmp_path: Path):
    monkeypatch.setenv("LOCALAPPDATA", str(tmp_path))
    monkeypatch.setattr(sys, "platform", "darwin")

    result = paths.data_dir()
    assert result == tmp_path / "iPASide"


def test_apple_support_status_running_on_macos(monkeypatch):
    monkeypatch.setattr(apple_support, "_is_windows", lambda: False)
    monkeypatch.setattr(sys, "platform", "darwin")
    monkeypatch.setattr(apple_support, "_macos_usbmuxd_running", lambda: True)

    report = apple_support.status()
    assert report["state"] == apple_support.RUNNING
    assert report["service_name"] == "usbmuxd"
    assert report["service_state"] == "RUNNING"
    assert "usbmuxd" in report["detail"]


def test_apple_support_status_stopped_on_macos_when_socket_missing(monkeypatch):
    monkeypatch.setattr(apple_support, "_is_windows", lambda: False)
    monkeypatch.setattr(sys, "platform", "darwin")
    monkeypatch.setattr(apple_support, "_macos_usbmuxd_running", lambda: False)

    report = apple_support.status()
    assert report["state"] == apple_support.STOPPED
    assert report["service_state"] == "STOPPED"


def test_doctor_checks_pass_on_macos(monkeypatch):
    monkeypatch.setattr(apple_support, "_is_windows", lambda: False)
    monkeypatch.setattr(sys, "platform", "darwin")
    monkeypatch.setattr(apple_support, "_macos_usbmuxd_running", lambda: True)

    amds = doctor._check_amds()
    assert amds["status"] == doctor.OK

    bonjour = doctor._check_bonjour()
    assert bonjour["status"] == doctor.OK
    assert "mDNSResponder" in bonjour["detail"]
