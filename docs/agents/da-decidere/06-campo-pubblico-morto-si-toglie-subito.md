# Un campo pubblico rimasto senza effetto si toglie subito

Tipo: lezione
Da: accessibilita
Effort: accessibilita
Stato: ti chiede
Cambia: docs/agents/come-decide.md
Area: tecnica
Fonte: accessibilita tickets/19

## Domanda

Tolto il nodo «Controls visible», il campo pubblico `controlsVisibleLabel` del tema come lo tratto?

## Claude proponeva

Deprecarlo con `@Deprecated` «non ha più effetto»: le app ospiti compilano ancora, si toglie alla prossima major.

## Il dev ha risposto

«Toglierlo subito»

## Regola

Un campo dell'API pubblica che non ha piu' effetto si toglie subito, anche se rompe l'API: la release dopo e' una major.
