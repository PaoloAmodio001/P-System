"""
A call that must end in time.

A test that waits for ever does not fail: it stops the run, or it is killed after
`mutation_support.HANG_SECONDS`, two minutes later and with no word of where it stopped.
`finishes_within` runs the call in a thread of its own and fails the test, naming the call, when
the call has not ended by the deadline. The thread is left behind as a daemon: a call that is
stuck cannot be stopped from outside, and the process ends without it.

The deadlines are far above what the call takes on the real source, so that a slow machine is
not taken for a stuck call.
"""

import threading

import pytest


def finishes_within(seconds: float, function, *args, **kwargs):
    """The result of `function(*args, **kwargs)`, or a failed test if it takes more than `seconds`."""
    outcome: dict = {}

    def run():
        try:
            outcome["result"] = function(*args, **kwargs)
        except BaseException as error:  # noqa: BLE001 - raised again in the test's thread
            outcome["error"] = error

    thread = threading.Thread(target=run, name=f"deadline:{getattr(function, '__name__', function)}", daemon=True)
    thread.start()
    thread.join(seconds)

    if thread.is_alive():
        pytest.fail(f"{getattr(function, '__qualname__', function)} DID NOT END WITHIN {seconds} SECONDS")
    if "error" in outcome:
        raise outcome["error"]
    return outcome["result"]
