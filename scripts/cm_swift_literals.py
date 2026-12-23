# [CM-CUSTOM F7/F9] Eigenes Hilfsmodul für cm-branding.py und cm-texts.py, nicht Teil von Upstream.
#
# Seit Blitztext 1.21 sind die deutschen Texte im Swift-Code zugleich die Schlüssel des
# Übersetzungskatalogs (Localizable.xcstrings). Diese Funktionen finden Textliterale samt
# verschachtelter Interpolationen und vergleichen sie mit den Katalogschlüsseln.
import re

SPEC = re.compile(r"%(?:\d+\$)?(?:lld|llu|ld|lu|lf|@|d|u|f|\.\d+f)")
WORD = re.compile(r"(?<![A-Za-z0-9_./\-])Blitztext(?![A-Za-z0-9_])")
_SIMPLE = {"n": "\n", "t": "\t", "r": "\r", "0": "\0", '"': '"', "'": "'", "\\": "\\"}


def _skip_literal(src: str, i: int) -> int:
    """i zeigt auf das öffnende Anführungszeichen; liefert die Stelle nach dem schließenden."""
    i += 1
    while i < len(src):
        ch = src[i]
        if ch == "\\":
            if src.startswith("\\(", i):
                i = _skip_interpolation(src, i)
            else:
                i += 2
            continue
        if ch == '"':
            return i + 1
        if ch == "\n":
            return i
        i += 1
    return i


def _skip_interpolation(src: str, i: int) -> int:
    depth, i = 1, i + 2
    while i < len(src) and depth:
        ch = src[i]
        if ch == '"':
            i = _skip_literal(src, i)
            continue
        depth += (ch == "(") - (ch == ")")
        i += 1
    return i


def literals(src: str):
    """Alle einzeiligen Textliterale als (Anfang, Ende); Kommentare und \"\"\"-Blöcke ausgenommen."""
    i = 0
    while i < len(src):
        if src.startswith("//", i):
            i = src.find("\n", i)
            if i < 0:
                return
        elif src.startswith("/*", i):
            i = src.find("*/", i)
            if i < 0:
                return
            i += 2
        elif src.startswith('"""', i):
            i = src.find('"""', i + 3)
            if i < 0:
                return
            i += 3
        elif src[i] == '"':
            end = _skip_literal(src, i)
            yield i, end
            i = end
        else:
            i += 1


def inner_literals(src: str, start: int, end: int):
    """Literale innerhalb der Interpolationen eines Literals."""
    i = start + 1
    while i < end - 1:
        if src.startswith("\\(", i):
            stop = _skip_interpolation(src, i)
            for a, b in literals(src[i + 2:stop - 1]):
                yield i + 2 + a, i + 2 + b
            i = stop
        else:
            i += 2 if src[i] == "\\" else 1


def norm_literal(literal: str) -> str:
    """Inhalt eines Swift-Literals, Interpolationen als \\0."""
    out, i, body = [], 0, literal[1:-1]
    while i < len(body):
        if body.startswith("\\(", i):
            out.append("\0")
            i = _skip_interpolation(body, i)
        elif body.startswith("\\u{", i):
            j = body.index("}", i)
            out.append(chr(int(body[i + 3:j], 16)))
            i = j + 1
        elif body[i] == "\\" and i + 1 < len(body):
            out.append(_SIMPLE.get(body[i + 1], body[i + 1]))
            i += 2
        else:
            out.append(body[i])
            i += 1
    return "".join(out)


def norm_key(key: str) -> str:
    """Katalogschlüssel in derselben Form: Platzhalter als \\0, %% als %."""
    return SPEC.sub("\0", key.replace("%%", "\1")).replace("\1", "%")
