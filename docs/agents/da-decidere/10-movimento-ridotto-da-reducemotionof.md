# Il movimento ridotto si legge solo da `reduceMotionOf`

Tipo: lezione
Da: accessibilita
Effort: accessibilita
Stato: da applicare
Cambia: docs/agents/come-decide.md
Area: tecnica
Fonte: accessibilita revisione domanda 1
Deciso: da sola · 2026-12-02
Motivo: stessa scelta in punteggio-pub tickets/23: la code review segnala sfondo, morph e crossfade che «ignorano `reduceMotionOf`», il dev tiene la correzione nell'effort e il codice la legge da `reduceMotionOf`

## Domanda

Su iOS «Riduci movimento» accende solo `reduceMotion`, mai `disableAnimations`: come legge il player il movimento ridotto?

## Claude proponeva

Solo `MediaQuery.disableAnimationsOf` nei punti con animazione: su iOS le animazioni restavano.

## Il dev ha risposto

«Leggere reduceMotion»

## Regola

Ogni animazione del player legge il movimento ridotto da `reduceMotionOf` (`lib/src/utils/accessibility/reduce_motion.dart`), mai da `disableAnimationsOf` da solo.
