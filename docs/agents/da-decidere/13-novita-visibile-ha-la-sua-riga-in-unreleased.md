# Novità visibile del pacchetto, riga in Unreleased

Tipo: lezione
Da: example-configuratore
Effort: example-configuratore
Stato: ti chiede
Cambia: docs/agents/come-decide.md
Area: tecnica
Fonte: example-configuratore revisione domanda 4
Deciso: da sola · 2026-12-02

## Domanda

Una capacita' nuova che l'utente del pacchetto vede (il DASH di YouTube nativo su Android) va nel `CHANGELOG.md`, se
la release la decide il dev?

## Claude proponeva

youtube-nativo-360p spec:108: «Nessuna dipendenza nuova, nessuna voce nel CHANGELOG ne' bump di versione (CLAUDE.md
del repo)».

## Il dev ha risposto

«Risposte del 02/12, tutte sulla proposta»: ticket 29, una riga in `# Unreleased` per il DASH nativo e la riga del
replay senza la traccia audio separata. Supera youtube-nativo-360p spec:108.

## Regola

Una capacita' nuova che l'utente del pacchetto vede si propone con la sua riga in `# Unreleased`, come una promessa cambiata (lezione 11); il bump di versione resta del dev.
