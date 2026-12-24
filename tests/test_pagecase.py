"""A case file built on PageCase keeps its functions: in QML a function of the same name replaces
the base's without a word (app/tests/qml/PageCase.qml). The hooks are there to be replaced."""
import re
from pathlib import Path

TESTS = Path(__file__).resolve().parent.parent / "app" / "tests"
HOOKS = {"beforeWindow", "openWindow", "setUp", "tearDown", "afterClose"}
FUNCTION = re.compile(r"^    function (\w+)\(", re.MULTILINE)


def test_base_functions_kept():
    base = set(FUNCTION.findall((TESTS / "qml" / "PageCase.qml").read_text())) - HOOKS
    files = [f for f in TESTS.rglob("tst_*.qml") if "\nPageCase {" in f.read_text()]
    assert base and files

    replaced = {f.name: sorted(base & set(FUNCTION.findall(f.read_text()))) for f in files}
    assert {name: taken for name, taken in replaced.items() if taken} == {}
