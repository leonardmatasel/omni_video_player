# Una funzione accessoria che blocca il play si spegne su quella piattaforma

Tipo: lezione
Da: youtube-ios-adattivi
Effort: youtube-ios-adattivi
Stato: ti chiede
Cambia: docs/agents/come-decide.md
Area: funzionale
Fonte: youtube-ios-adattivi tickets/08
Deciso: da sola · 2026-12-02

## Domanda

Su iOS l'anteprima dello scrubbing apre un secondo AVPlayer sullo stesso HLS `data:` di YouTube, e i 401 di googlevideo
lasciano fermo il player principale: l'anteprima resta, o si toglie?

## Claude proponeva

L'anteprima resta, ma si apre al trascinamento e non all'avvio, così il secondo AVPlayer non gira insieme al play.

## Il dev ha risposto

«Niente su YouTube iOS»

## Regola

Una funzione accessoria (l'anteprima dello scrubbing) che fa fallire la riproduzione su una piattaforma si spegne solo per quella sorgente e piattaforma: non si cerca di aggirarla.
