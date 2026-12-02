# Nel pacchetto vince la soluzione migliore che non aggiunge peso né lavoro a chi lo usa

Tipo: lezione
Da: youtube-nativo-360p
Effort: youtube-nativo-360p
Stato: da applicare
Cambia: docs/agents/come-decide.md
Area: tecnica
Fonte: youtube-nativo-360p Q8
Deciso: da sola · 2026-12-02
Motivo: il dev scrive il perché: è una libreria usata da molti, conta che abbia poche dipendenze e pesi poco rispetto ai concorrenti, ma che sia la migliore

## Domanda

Gli stream VISIONOS arrivano lenti con le richieste aperte del player: quale strada per la piena velocità?

## Claude proponeva

«Corta · così com'è (consigliata)»: ticket 01 invariato (~25 righe), poi la prova sul Samsung; se va a scatti, il DASH in un effort a parte. Margine 1,1× a 480p, possibili pause.

## Il dev ha risposto

«qual è la differenza tra manifest DASH e proxy locale? ricordiamo che questa è una libreria e che la useranno in molti e quello che conta è che abbiano poche dipendenze e che non pesi troppo rispetto ai competitor ma anche che sia la migliore»; poi «Manifest DASH», senza dipendenze nuove e senza configurazione per chi usa il pacchetto.

## Regola

Nel pacchetto si propone la soluzione migliore per chi lo usa, senza dipendenze nuove e senza configurazione in più nelle sue app (niente proxy su 127.0.0.1), anche se costa più righe; la via corta con un limite noto va fra le opzioni col suo contro.
