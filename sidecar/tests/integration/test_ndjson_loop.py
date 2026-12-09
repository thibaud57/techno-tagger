import asyncio
import logging
import threading
from dataclasses import dataclass
from pathlib import Path
from typing import TYPE_CHECKING, Final
from unittest.mock import patch

import keyring
import pytest
from log_capture import messages_of
from memory_keyring import FailingKeyring
from ndjson_loop import (
    EXPECT_TIMEOUT,
    LEAVING,
    conversation,
    drive,
    line,
    line_of,
    start_command,
)

from tagger import __main__ as main
from tagger import handlers

if TYPE_CHECKING:
    from collections.abc import Callable

    from ndjson_loop import Conversation

    from tagger.handlers import CurrentRun
    from tagger.protocol import Event, ExtractPlaylist, StartTagging

# Laisse la boucle lire la relance pendant que le run meurt : un refus part en quelques ms.
REFUSAL_GRACE: Final = 0.05


def test_answers_a_version_request() -> None:
    events = drive(line("get_version"))

    assert events[0]["event"] == "version"
    assert "api_key_configured" in events[0]


def test_answers_a_version_request_then_an_error_when_the_keyring_is_unreadable() -> None:
    keyring.set_keyring(FailingKeyring())

    events = drive(line("get_version"))

    assert [event["event"] for event in events] == ["version", "error"]
    assert events[0]["api_key_configured"] is False
    assert events[1]["code"] == "keyring_unavailable"


@pytest.mark.parametrize(
    "rejected",
    [
        line("list_playlists", playlist_path="C:/x", extra=1),
        "pas du json\n",
        line("unheard_of"),
    ],
    ids=["undeclared-field", "not-json", "unknown-command"],
)
def test_a_rejected_line_does_not_stop_the_loop(rejected: str) -> None:
    events = drive(rejected + line("get_version"))

    assert events[0]["event"] == "error"
    assert events[0]["code"] == "malformed_command"
    assert events[1]["event"] == "version"


def test_a_malformed_extraction_touches_no_file(extraction: dict[str, object]) -> None:
    """La validation precede l'execution : le handler n'est jamais atteint, donc meme
    le dossier destination reste a creer.
    """
    events = drive(line_of({**extraction, "extra": 1}))

    assert events[0]["code"] == "malformed_command"
    assert not Path(str(extraction["destination_folder"])).exists()


def test_an_empty_line_produces_nothing() -> None:
    events = drive("\n" + line("get_version"))

    assert len(events) == 1


@pytest.fixture
def extraction_waits_for_version(monkeypatch: pytest.MonkeyPatch) -> None:
    """L'extraction ne part qu'une fois `get_version` repondu : l'ordre est impose, pas
    espere. Si la boucle restait bloquee par la copie, la reponse ne viendrait jamais et
    l'attente expirerait.
    """
    answered = threading.Event()
    real_extract = handlers.handle_extract_playlist
    real_version = handlers.handle_get_version

    def blocked_extract(command: ExtractPlaylist, emit: Callable[[Event], None]) -> Event:
        assert answered.wait(timeout=EXPECT_TIMEOUT), "la boucle est restee bloquee par la copie"
        return real_extract(command, emit)

    def answering_version() -> Event:
        version = real_version()
        answered.set()
        return version

    monkeypatch.setattr(main, "handle_extract_playlist", blocked_extract)
    monkeypatch.setattr(main, "handle_get_version", answering_version)


@pytest.mark.usefixtures("extraction_waits_for_version")
def test_answers_a_version_request_while_an_extraction_is_in_progress(
    extraction: dict[str, object],
) -> None:
    """La copie ne gele pas la lecture de stdin : une commande courte passe devant.

    Sans cela, fermer la fenetre pendant l'extraction d'une grosse bibliotheque
    laissait le `shutdown` dans le pipe jusqu'a la fin des transferts.
    """
    events = drive(line_of(extraction) + line("get_version"))

    names = [event["event"] for event in events]
    assert names.index("version") < names.index("extraction_finished")


@pytest.mark.usefixtures("extraction_waits_for_version")
def test_refuses_a_second_extraction_while_one_is_in_progress(
    extraction: dict[str, object],
) -> None:
    """Regression : sans extraction retenue, la premiere finissait parfois avant la
    lecture de la seconde et rien n'etait refuse.
    """
    events = drive(line_of(extraction) * 2 + line("get_version"))

    refusals = [event for event in events if event["event"] == "error"]
    assert [(event["code"], event["params"]) for event in refusals] == [
        ("phase_busy", {"phase": "extraction"})
    ]
    assert [event["event"] for event in events].count("extraction_finished") == 1


@dataclass(frozen=True, slots=True)
class EndlessRun:
    """Un run sans fin, dont la mort est a la main du test."""

    started: asyncio.Event
    release: asyncio.Event


@pytest.fixture
def endless_tagging(monkeypatch: pytest.MonkeyPatch) -> EndlessRun:
    """Un run sans fin qui met du temps a mourir, comme le vrai dont la sortie du cache
    attend les telechargements en vol : il ne meurt que quand le test relache `release`.
    Borne : une annulation perdue echoue, sans geler.
    """
    run = EndlessRun(started=asyncio.Event(), release=asyncio.Event())

    async def endless(
        command: StartTagging,
        emit: Callable[[Event], None],
        adopt: Callable[[CurrentRun], None],
    ) -> Event:
        run.started.set()
        try:
            await asyncio.wait_for(asyncio.Event().wait(), timeout=EXPECT_TIMEOUT)
        finally:
            await asyncio.wait_for(run.release.wait(), timeout=EXPECT_TIMEOUT)
        raise AssertionError("un run annule ne rend jamais son evenement de fin")

    monkeypatch.setattr(main, "handle_start_tagging", endless)
    return run


@pytest.mark.asyncio
async def test_a_cancelled_run_leaves_the_loop_alive(
    tmp_path: Path, endless_tagging: EndlessRun
) -> None:
    """`CancelledError` termine la tache sans remonter au TaskGroup, qui l'ignore."""
    endless_tagging.release.set()

    async with conversation() as talk:
        talk.send(**start_command(tmp_path))
        await endless_tagging.started.wait()
        talk.send(command="cancel_run")
        talk.send(command="get_version")
        await talk.expect("version")

    assert [event["event"] for event in talk.events] == ["version"]


@pytest.mark.asyncio
async def test_a_run_started_right_after_a_cancellation_is_not_refused(
    tmp_path: Path, endless_tagging: EndlessRun
) -> None:
    """Regression : le run annule mourait encore quand la relance arrivait, qui repartait
    en `phase_busy` du run, code que l'interface lit comme un run qui continue.
    """
    async with conversation() as talk:
        talk.send(**start_command(tmp_path))
        await endless_tagging.started.wait()
        talk.send(command="cancel_run")
        talk.send(**start_command(tmp_path))
        # Attente negative, la plus courte qui laisse la boucle lire la relance : qu'elle
        # n'ait pas a attendre la mort du run ne se voit que par le refus qu'elle emet
        await asyncio.sleep(REFUSAL_GRACE)
        endless_tagging.release.set()
        talk.shut_down()

    assert [event for event in talk.events if event["event"] == "error"] == []


def test_waits_for_an_extraction_before_leaving_on_shutdown(extraction: dict[str, object]) -> None:
    """`shutdown` annule un run de re-tagging mais attend une extraction.

    Le run ne tient que du reseau et de la memoire ; une copie coupee en vol
    laisserait un fichier a moitie ecrit dans la destination de l'utilisateur.
    """
    events = drive(line_of(extraction) + line("shutdown"))

    assert [event["event"] for event in events].count("extraction_finished") == 1


@LEAVING
@pytest.mark.asyncio
async def test_the_loop_ends_without_answering_anything_further(
    leave: Callable[[Conversation], None],
) -> None:
    async with conversation() as talk:
        leave(talk)
        talk.send(command="get_version")

    assert talk.events == []


@pytest.mark.parametrize(
    ("commands", "reason"),
    [(line("shutdown"), "shutdown"), ("", "eof")],
    ids=["shutdown", "end-of-input"],
)
def test_logs_why_the_loop_stopped(
    caplog: pytest.LogCaptureFixture, commands: str, reason: str
) -> None:
    caplog.set_level(logging.INFO, logger=main.__name__)

    drive(commands)

    assert messages_of(caplog, main.__name__) == [f"sidecar stopped reason={reason}"]


def test_logs_a_crash_as_the_reason_the_loop_stopped(caplog: pytest.LogCaptureFixture) -> None:
    caplog.set_level(logging.INFO, logger=main.__name__)

    with (
        patch.object(main, "_dispatch", autospec=True, side_effect=RuntimeError),
        pytest.raises(ExceptionGroup),
    ):
        drive(line("get_version"))

    assert "sidecar stopped reason=crash" in messages_of(caplog, main.__name__)
