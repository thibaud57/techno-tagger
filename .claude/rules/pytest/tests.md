---
paths:
  - "sidecar/tests/**/*.py"
---

# pytest : tests du sidecar

## À faire
- Typer un remplaçant de test sous n'importe quelle signature par le Protocol `Replacement` de `tests/helpers/stubs.py`, jamais par `Callable[..., T]`
- Mocker le client techno-scraper par le `MockTransport` natif d'httpx2, injecté via le paramètre `transport` du client : `respx` et `pytest-httpx` ne supportent pas httpx2 (cf. [httpx2/client.md](../httpx2/client.md))
- `pytest.raises(MonErreur, match=...)` et `excinfo.group_contains(...)` pour l'`ExceptionGroup` d'un `TaskGroup`

## À éviter
- Un import du harnais de run (`tagging_api`) dans un double unitaire (HTTP, audio, enregistrements)

## Gotchas
- pytest-asyncio 1.0 : fixture `event_loop` supprimée, remplacée par `loop_scope` de `@pytest.mark.asyncio` ; `event_loop_policy` dépréciée en 1.4
