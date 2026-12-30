# Widget Spotify

Un riquadro sul desktop di **Windows** con il brano in ascolto su Spotify, i comandi e le tue playlist.

- Copertina con il disco che gira, titolo, tempo e ultimi tre brani.
- Colori presi dalla copertina e onde che seguono il volume del PC.
- Play, pausa, prima, dopo, casuale, ripeti e spostamento nel brano.
- Le tue playlist a destra: un clic e partono.

## Installazione

Servono Windows e il programma Spotify per PC.

1. **Code**, **Download ZIP**, poi **Estrai tutto** in una cartella che non sposterai.
2. Doppio clic su `Widget.vbs`.
3. Per farlo partire con Windows: **Windows + R**, scrivi `shell:startup` e metti lì un collegamento a `Widget.vbs`.

Per toglierlo: tasto destro, **Chiudi il widget**, poi elimina il collegamento e la cartella.

## Come si usa

| Azione | Come |
| --- | --- |
| Spostarlo | Trascinalo |
| Cambiare misura | Tasto destro, **Cambia misura**, poi rotella o angolo in basso a destra |
| Aprire Spotify | Doppio clic sulla copertina |
| Mettere in cima o nascondere una playlist | Tasto destro sulla playlist |

## Come funziona

Legge i dati che Spotify passa a Windows: **non chiede l'accesso al tuo account**. Posizione, brani recenti e scelte restano in `%LOCALAPPDATA%\SpotifyWidget`. Va in rete solo per scaricare da Spotify le copertine delle playlist.

Le playlist si leggono dalla finestra di Spotify e partono premendo i suoi pulsanti. Se Spotify è a icona, la finestra può comparire per un secondo. Un aggiornamento di Spotify può richiedere modifiche a questa parte.

## Altri progetti

Video e novità su TikTok: [@sono.pico](https://www.tiktok.com/@sono.pico). Se il widget ti piace, lascia una stella ⭐ e segui [sono-pico](https://github.com/sono-pico) su GitHub.

## Licenza

[MIT](LICENSE). Progetto personale, non affiliato a Spotify.
