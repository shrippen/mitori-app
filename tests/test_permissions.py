"""Nothing asks for a permission through Qt: beside an accessibility service (KDE Connect) Qt shows
no question on Android and answers "denied". phone-camera's `ask` does it (services)."""
import pathlib
import re

APP = pathlib.Path(__file__).resolve().parent.parent / "app"
QT_ASKS = re.compile(r"requestPermission|\b(Camera|Microphone|Location|Bluetooth|Contacts|Calendar)Permission\s*\{\s*$", re.M)


def test_nothing_asks_through_qt():
    files = [f for folder in ("qml", "services", "platform") for f in (APP / folder).rglob("*") if f.suffix in (".qml", ".cpp", ".h")]
    asking = [str(f.relative_to(APP)) for f in files if QT_ASKS.search(f.read_text(encoding="utf-8"))]
    assert files and asking == []
