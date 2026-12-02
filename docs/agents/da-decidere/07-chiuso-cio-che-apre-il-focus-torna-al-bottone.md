# Chiuso cio' che un bottone ha aperto, il focus torna al bottone

Tipo: lezione
Da: accessibilita
Effort: accessibilita
Stato: applicata
Ticket: punteggio-pub/tickets/02-chiuso-cio-che-apre-il-focus-torna-al-bottone.md
Cambia: docs/agents/come-decide.md
Area: funzionale
Fonte: accessibilita tickets/23
Deciso: da sola · 2026-12-01
Motivo: il dev ha scritto il perche': senza, il lettore riparte «da capo tutta la pagina»; lo stesso chiede per lo schermo intero (tickets/21).

## Domanda

Aperto un pannello col tocco del lettore e chiuso con «Dismiss», dove va il focus?

## Claude proponeva

Dove stava all'apertura (`primaryFocus`): da tastiera il bottone, col lettore nessuno, e il lettore ripartiva dall'inizio.

## Il dev ha risposto

«però una volta fatto dismiss deve ritornare sul bottone e non da capo tutta la pagina»

## Regola

Una vista aperta da un bottone (pannello, schermo intero) riporta il focus a quel bottone alla chiusura, col lettore come da tastiera; aperta in altro modo, focus di default.
