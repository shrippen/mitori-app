"""The voice is looked for in Japanese only: QTextToSpeech::findVoices switches Android's engine
through every language it has, some 80, and held up each start of the app for seconds."""
import pathlib
import re

APP = pathlib.Path(__file__).resolve().parent.parent / "app"
EVERY_LANGUAGE = re.compile(r"\b(findVoices|allVoices|availableLocales)\s*\(")
COMMENT = re.compile(r"//.*")


def test_no_search_through_every_language():
    files = [f for folder in ("player", "services") for f in (APP / folder).glob("*.cpp")]
    searching = [f.name for f in files if EVERY_LANGUAGE.search(COMMENT.sub("", f.read_text(encoding="utf-8")))]
    assert files
    assert searching == []
