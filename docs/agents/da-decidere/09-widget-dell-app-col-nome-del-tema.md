# Un widget dell'app mostrato dal player prende il nome dal tema

Tipo: lezione
Da: accessibilita
Effort: accessibilita
Stato: ti chiede
Cambia: docs/agents/come-decide.md
Area: tecnica
Fonte: accessibilita tickets/25

## Domanda

I loader personalizzati (come quelli dell'esempio) sono muti per TalkBack: chi ci mette il nome?

## Claude proponeva

Ruling del ticket 02: il nome lo ha solo il `LoaderIndicator` di default, fuso col nodo radice; il loader dell'app resta com'e'.

## Il dev ha risposto

«Il pacchetto»

## Regola

Un widget che l'app ospite passa al player (loader e simili) si legge col nome del tema del pacchetto, in `ExcludeSemantics` sotto un nodo solo: l'accessibilita' non si lascia all'app.
