# Lo schermo intero cresce dal posto inline, in un OverlayEntry, senza Hero

La transizione verso lo schermo intero e' un'animazione nostra (`open_fullscreen.dart`): il player condiviso, unico
e con la `GlobalKey`, si sposta nell'`OverlayEntry` dello schermo intero e da li' cresce dal rettangolo del posto
inline. Rotazione e barre di sistema cambiano solo a crescita finita, e all'uscita prima del ritorno.

## Considered Options

- `Hero`: vola solo fra pagine di rotte, mentre lo schermo intero sta in un `OverlayEntry` per restare sopra quelli
  dell'app (6.0.3); collide con la `GlobalKey` (flutter#57969); le platform view non si fotografano.
- Un secondo widget video per lo schermo intero, come chewie o media_kit: sul web `video_player_web` ha un solo
  `<video>` (flutter#124210).
