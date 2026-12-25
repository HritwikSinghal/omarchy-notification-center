#!/usr/bin/env python3
"""End-to-end test of reading a notification's full text (tests/e2e/nce).

A row shows one line of title and one of body; the chevron, or Right, opens it
to all of it. Same isolated session, helpers and output as smoke.py. To run
both at once, give each its own short TMPDIR (docs/TESTING.md).

    tests/e2e/fulltext.py [OUTPUT_DIR]
"""

import sys
import time

import smoke
from smoke import ctrl, items, key, nce, notify, open_panel, shot, state, toggle, until

ROW = 88            # a closed row
LIST_MAX = 1080 * 0.65
# The chevron of the list's second row on the 1920x1080 test screen: the card
# hangs 12 px from the right edge, the button is 28 px wide.
CHEVRON = (1869, 383)

# The message that prompted this: 200 characters, cut mid-word by its sender.
LONG = ("Windows pod is alive but not responding to RDP, and auto-recovery didn't bring it back. "
        "Run `winpodx pod restart` to recycle the container.(agent unreachable - /health socket error: "
        "[Errno 104] Connec")
LINES = "\n".join(f"line {i} of a long log" for i in range(1, 121))
URL = "https://example.invalid/" + "a" * 200


def mouse(verb, *args):
    nce("run", "omarchy-agent-computer", verb, *map(str, args), "--foreground")


def open_texts(s):
    return s["list"]["openTexts"]


def selected(s):
    return s["list"]["selectedKey"]


def select(what, *presses):
    """Presses keys and waits for the selection to land on another row."""
    before = selected(state())
    for press in presses:
        key("-k", press)
    return selected(until(what, lambda s: selected(s) not in ("", before)))


def stays(what, predicate, seconds=0.5):
    """For a press that must change nothing: true now and a moment later."""
    time.sleep(seconds)
    until(what, predicate, timeout=0.3)


def run_scenario():
    notify("Log", "Build output", LINES)
    notify("Link", "Shared a link", URL)
    notify("winpodx", "WinPodX", "Windows pod started")
    notify("winpodx", "WinPodX", LONG)
    notify("Chat", "Ana", "Are we still on?")
    until("all 5 notifications reach the history", lambda s: s["history"]["all"] == 5, timeout=30)

    open_panel("panel opens")
    until("it lists every row", lambda s: items(s) == 5)

    # Keyboard. A row that fits has nothing to open.
    select("Down selects Chat", "Down")
    key("-k", "Right")
    stays("Right on a row that fits does nothing", lambda s: open_texts(s) == [] and items(s) == 5)
    long_row = select("Down selects the long message", "Down")
    shot("10-row-closed.png")
    key("-k", "Right")
    until("Right opens its full text", lambda s: open_texts(s) == [long_row])
    until("the row grew to fit it", lambda s: s["list"]["openHeights"][long_row] > ROW + 30)
    shot("11-row-open.png")
    notify("Chat", "Ana", "Still there?")
    until("a new arrival leaves the open row open",
          lambda s: items(s) == 6 and open_texts(s) == [long_row] and selected(s) == long_row, timeout=30)
    key("-k", "Left")
    until("Left closes the text and leaves the group open", lambda s: open_texts(s) == [] and items(s) == 6)
    key("-k", "Left")
    until("Left again folds the group", lambda s: items(s) == 5)
    key("-k", "Right")
    until("Right unfolds the group first", lambda s: items(s) == 6 and open_texts(s) == [])
    key("-k", "Right")
    until("then opens the text", lambda s: open_texts(s) == [long_row])
    ctrl("e", shift=True)
    until("Ctrl+Shift+E closes the text with the groups", lambda s: open_texts(s) == [] and items(s) == 4)
    ctrl("e")
    until("Ctrl+E brings the rows back", lambda s: items(s) == 6)
    key("-k", "Right")
    until("under Expand all, Right opens the text at once when no row is held back",
          lambda s: open_texts(s) == [long_row])
    key("-k", "Escape")

    # Reading a match without giving up the search.
    key("errno 104")
    until("search finds text the closed row cuts off", lambda s: s["search"] == "errno 104" and items(s) == 1)
    key("-k", "Down")
    until("the open row is still open in the results", lambda s: open_texts(s) == [selected(s)])
    shot("12-search-open.png")
    key("-k", "Left")
    until("Left closes it", lambda s: open_texts(s) == [] and s["search"] == "errno 104")
    key("-k", "Left")
    key("-k", "Right")
    stays("Left and Right move the caret inside the query", lambda s: open_texts(s) == [] and items(s) == 1)
    key("-k", "Right")
    until("Right at the end of the query opens it", lambda s: open_texts(s) == [long_row])
    key("-k", "Escape")
    key("-k", "Escape")
    until("Esc clears the search", lambda s: s["search"] == "" and items(s) == 6)

    toggle()
    until("panel closes", lambda s: not s["opened"])
    open_panel("panel reopens")
    until("every row is closed again", lambda s: open_texts(s) == [])

    # Text taller than the list, and a word too long to wrap at a space.
    log_row = select("Up selects the long log, the last row", "Up")
    key("-k", "Right")
    until("the log opens past the list's height", lambda s: s["list"]["openHeights"][log_row] > LIST_MAX)
    until("the list fills its limit and no more", lambda s: LIST_MAX - 1 <= s["list"]["height"] <= LIST_MAX + 1)
    shot("13-taller-than-list.png")
    key("-k", "Left")
    link_row = select("Up selects the link", "Up")
    key("-k", "Right")
    until("the link opens", lambda s: s["list"]["openHeights"][link_row] > ROW)
    shot("14-long-word.png")

    # Mouse: groups now run Chat (2 rows), winpodx, Link, Log. Folding all of
    # them leaves winpodx second, a header and a row below Chat.
    ctrl("e", shift=True)
    until("every group folded", lambda s: items(s) == 4 and open_texts(s) == [])
    key("-k", "Escape")
    time.sleep(0.3)
    shot("15-chevrons.png")
    mouse("click", *CHEVRON)
    until("clicking the chevron opens the row, not its app",
          lambda s: open_texts(s) == [long_row] and s["opened"])
    shot("16-opened-by-mouse.png")
    mouse("click", *CHEVRON)
    until("clicking it again closes the row", lambda s: open_texts(s) == [] and s["opened"])

    # The wheel reaches the end of an open row and stops there.
    select("Up selects the log", "Up")
    key("-k", "Right")
    until("the log is open", lambda s: open_texts(s) == [log_row])
    time.sleep(0.4)
    mouse("scroll", 12, 1600, 400)
    time.sleep(0.4)
    end = state()["list"]["scrolled"]
    shot("17-scrolled-to-end.png")
    mouse("scroll", 3, 1600, 400)
    stays("the wheel stops at the end of the text", lambda s: end > 0 and s["list"]["scrolled"] == end)


if __name__ == "__main__":
    sys.exit(smoke.main(run_scenario))
