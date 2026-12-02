# Cio' che dipende dal lettore di schermo segue il lettore com'e' adesso

Tipo: lezione
Da: accessibilita
Effort: accessibilita
Stato: ti chiede
Cambia: docs/agents/come-decide.md
Area: tecnica
Fonte: accessibilita tickets/24

## Domanda

Un player YouTube nato in modalita' nativa senza lettore: se il lettore si accende dopo, la WebView resta nel lettore?

## Claude proponeva

Q17: la scelta si fa alla nascita del controller; se il lettore si accende a video aperto vale dal video dopo.

## Il dev ha risposto

«show player controls e la sagoma sul video non si deve vedere con l'accessibilità per i video webview»

## Regola

Un comportamento legato al lettore di schermo si legge da `MediaQuery.accessibleNavigationOf(context)` a ogni build, non una volta alla nascita del controller.
