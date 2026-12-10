---
paths:
  - "sidecar/src/tagger/__main__.py"
  - "sidecar/build.py"
  - "sidecar/src/tagger/core/observability.py"
  - "sidecar/tests/unit/core/test_sentry_payload.py"
---

# Sentry : SDK Python

## À faire
- Poser `data_collection` avec chaque catégorie fermée, `stack_frame_variables: False` compris : le SDK collecte toute catégorie omise (`include_local_variables` et `send_default_pii` n'existent plus depuis la 3.0)
- Fixer `server_name` sur une constante : sans valeur, le nom de la machine de l'utilisateur part avec chaque événement
- Poser un `before_send` qui masque les chemins utilisateur et l'étendre chaque fois qu'un nouveau champ transporte une donnée locale
- Masquer tout message d'exception hors de `_SAFE_MESSAGE_TYPES` et n'y ajouter un type que si son message est construit sans chemin, nom de fichier, `track_id` ni valeur reçue de l'API
- Ne passer aucune donnée sensible à `set_extra`, `set_context` ni `set_tag` : le SDK n'a plus d'`EventScrubber` ni d'option `event_scrubber` depuis la 3.0, aucun denylist ne s'applique (`client.py` et `consts.py` de 3.0.2, lus le 2026-12-10)
- Poser la même `release` que côté Angular, préfixe compris (`techno-tagger@X.Y.Z`) : le paquet s'appelle `tagger` et sans le préfixe `nom@` Sentry ne classe plus les versions
- Renseigner `environment` pour que les runs de développement ne consomment pas le quota des utilisateurs
- Couvrir l'appel à `init()` d'un `try/except` : une remontée d'erreurs cassée ne doit jamais empêcher l'application de démarrer
- Provoquer l'événement de test depuis l'application installée par `TECHNO_TAGGER_SENTRY_SELFTEST=1` (PRODUCTION.md § Observabilité) et confirmer son arrivée dans Sentry avant de considérer l'observabilité en place
- Tester sur l'enveloppe réellement construite (`test_sentry_payload.py`) : variables de frame, `server_name`, `data_collection` résolu

## À éviter
- Envoyer des événements métier (morceau résolu, run terminé) : le quota de 5 000 par mois se remplit et le vrai crash est jeté
- Activer `send_default_pii` pour « avoir plus de contexte »
- Ajouter un écran de consentement en croyant régler le sujet : ce qui protège est ce que le SDK envoie
- Oublier `pyinstaller-hooks-contrib` et son `hook-sentry_sdk.py` : les intégrations disparaissent sans message clair (cf. [pyinstaller/build.md](../pyinstaller/build.md))

## Gotchas
- `sentry_sdk.init()` peut planter dans le binaire figé : les intégrations sont importées par `importlib.import_module` et le SDK n'intercepte que `DidNotEnable` et `SyntaxError`, pas `ImportError`
- `LoggingIntegration` ouvre trois canaux par défaut : `breadcrumb_level=INFO` (tout log INFO devient un breadcrumb attaché au prochain événement, chemin complet ou titre de morceau compris), `level=INFO` (logs Sentry) et `event_level` (événements). Les fermer par `None` tous les trois. En 2.x, `level` réglait les breadcrumbs et `sentry_logs_level` les logs : passer en 3.0 un `level=None` seul laisserait les breadcrumbs ouverts
- 3.0.0 : `UnraisablehookIntegration` devient une intégration par défaut que le hook de `pyinstaller-hooks-contrib` 2026.10 ne liste pas : `tagger.spec` la déclare en `hiddenimports`, sans quoi `init()` lève dans le binaire figé. `just smoke-sidecar` (DSN vide) ne l'exerce pas : après une montée du SDK, lancer le binaire figé avec `TECHNO_TAGGER_SENTRY_SELFTEST=1` et un DSN non vide, et vérifier l'absence de `sentry initialization failed` dans le log
- 3.0.0 : `data_collection` est la seule option de collecte et la catégorie `mcp` apparaît ; une montée qui ajoute une catégorie la laisse ouverte, le garde-fou de `test_sentry_payload.py` la signale (`data_collection.py` de 3.0.2, 2026-12-10)
- 2.68.0 : `enable_logs` et `enable_metrics` deviennent des no-op, suppression à la prochaine majeure. Les exemples 1.x sont invalides (`with_locals` renommé `include_local_variables`, API Hub remplacée par les scopes)

> Ces réglages ne dispensent pas du scrubbing : ils ferment les canaux les plus larges, pas tous. La clé API ne doit apparaître dans aucun event (cf. [keyring/secrets.md](../keyring/secrets.md) et [ADR-014](../../../docs/adrs/014-observabilite-sentry-et-rgpd.md)).

## Exemples
```python
# ✅ tous les réglages posés explicitement, y compris le canal breadcrumbs
sentry_sdk.init(
    dsn=SENTRY_DSN,
    release=RELEASE,                   # f"{APP_NAME}@{__version__}", identique côté Angular
    environment="production",
    data_collection={                  # posée : toute catégorie omise est collectée
        "user_info": False,
        "cookies": {"mode": "off"},
        "http_headers": {"request": {"mode": "off"}},
        "http_bodies": [],
        "url_query_params": {"mode": "off"},
        "graphql": {"document": False, "variables": False},
        "gen_ai": {"inputs": False, "outputs": False},
        "mcp": {"inputs": False, "outputs": False},
        "database_query_data": False,
        "queues": False,
        "stack_frame_variables": False,  # variables de frame : chemins, titres, clé API
    },
    server_name="techno-tagger",       # sinon : nom de machine de l'utilisateur
    before_send=scrub_event,
    integrations=[LoggingIntegration(level=None, event_level=None, breadcrumb_level=None)],  # coupe les trois canaux de log
    auto_enabling_integrations=False,
)

# ❌ défauts laissés en place : variables locales et hostname partent avec chaque event
sentry_sdk.init(dsn=SENTRY_DSN)
```
