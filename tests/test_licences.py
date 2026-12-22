"""The README names everything the app ships under a licence of its own (app/third_party)."""
import pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent


def test_readme_names_what_ships():
    readme = (ROOT / "README.md").read_text(encoding="utf-8")
    licence = readme[readme.index("## Lizenz"):]
    missing = [n for n in ("QtKeychain", "ZXing-C++", "libzueci", "librscpp", "Monocypher", "phone-camera", "OpenSSL", "libomp", "libspeechd") if n not in licence]
    assert missing == []


def test_licence_texts_ship():
    """Every text the README promises lies in app/third_party and is a resource of the app."""
    cmake = (ROOT / "app" / "CMakeLists.txt").read_text(encoding="utf-8")
    for text in ("openssl/ATTRIBUTION.txt", "openssl/LICENSE.txt", "libomp/ATTRIBUTION.txt", "libomp/LICENSE.TXT"):
        assert (ROOT / "app" / "third_party" / text).is_file(), text
        assert f"third_party/{text}" in cmake, text


def test_camera_licence_ships():
    """The camera module is a submodule beside the app; its text is in "About Mitori" all the same."""
    text = "phone-camera/LICENSE"
    assert (ROOT / "third_party" / text).is_file()
    assert f"../third_party/{text}" in (ROOT / "app" / "CMakeLists.txt").read_text(encoding="utf-8")
    assert f":/licences/{text}" in (ROOT / "app" / "services" / "appearance.cpp").read_text(encoding="utf-8")
