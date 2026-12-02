# Promessa del CHANGELOG cambiata, riga in Unreleased

Tipo: lezione
Da: youtube-live
Effort: youtube-live
Stato: da applicare
Cambia: docs/agents/come-decide.md
Area: tecnica
Fonte: youtube-live revisione domanda 1
Deciso: da sola · 2026-12-02

## Domanda

Un cambio di comportamento che smentisce una promessa scritta nel `CHANGELOG.md` (5.0.0: «captions stay off») va nel
`CHANGELOG.md`, se la release la decide il dev?

## Claude proponeva

Niente voce nel `CHANGELOG.md` né bump di versione: la release la decide il dev (`CLAUDE.md`). Riga della mappa
barrata, superata da `domande/01`.

## Il dev ha risposto

«Rispettare l'impostazione dell'utente: via `disableCaptions`, resta `cc_load_policy=0`; una riga nel CHANGELOG che
cambia la promessa del 5.0.0.»

## Regola

Un cambio che smentisce una promessa scritta nel `CHANGELOG.md` si propone con la sua riga in `# Unreleased`; il bump di versione resta del dev.
