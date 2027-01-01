# bezel-nucleus

Desktop **Hyprland + Quickshell** per Arch Linux e derivate (provato su CachyOS, Hyprland 0.57, Quickshell 0.3.2).

![Desktop](docs/desktop.webp)

- **Base**: [nucleus-shell](https://github.com/xZepyx/nucleus-shell) (configurazione, impostazioni, barra laterale, plugin)
- **Stile, launcher, lock screen, scorciatoie**: bezel-hyprland v0.2.0, la versione precedente di questa repo (commit `2e1b97d`)
- **Pannelli** (calendario/meteo, mappa dei workspace, rete, audio, media, notifiche, tempo d'uso): [darciarch](https://github.com/darciarch/darciarch-quickshell-dotfiles), con i colori di bezel
- **Pallini privacy** nella barra: [privacy-dots](https://github.com/alvaniss/privacy-dots)

| | |
|---|---|
| ![Calendario e meteo](docs/time.webp) | ![Mappa dei workspace](docs/map.webp) |
| ![Launcher](docs/launcher.webp) | ![Lock screen](docs/lock.webp) |

## Installazione

Serve Arch Linux o una derivata già installata, con un utente che può usare `sudo` e la rete attiva.

```sh
git clone https://github.com/tudisco2005/bezel-hyprland.git
cd bezel-hyprland
./install.sh
```

Lo script chiede cosa installare, poi:

1. **aggiorna il sistema** e installa i pacchetti mancanti (`pacman -Syu`: su Arch installare pacchetti nuovi su un sistema non aggiornato non è supportato);
2. salva ogni file che sostituisce in `~/.local/state/bezel-nucleus/backup/`;
3. copia la configurazione in `~/.config`, con il layout di tastiera del sistema.

Per avere tutto senza domande, come sulla macchina di prova:

```sh
./install.sh --all --greeter --yes
```

| Opzione | |
|---|---|
| `--all` | tutti i componenti |
| `--only gnome,undo` | solo questi (`core` c'è sempre) |
| `--greeter` | anche la schermata di login (greetd), al posto del display manager attuale |
| `--yes` | risposta predefinita a ogni domanda |
| `--no-packages` | solo i file di configurazione |
| `--link` | collegamenti alla repo invece di copie, comodo per modificarla |

**Componenti**: `core`, `nettraffic`, `acer` (solo sui portatili Acer Nitro e Predator), `gnome`, `undo`, `usbtree`, `hyprmod`, `yazi`, `btop`, `lazygit`, `fastfetch`, `starship`, `zathura`, `imv`, `zed`, `nvim`.

> `nvim` installa [LazyVim](https://www.lazyvim.org). Se hai già una tua configurazione di neovim, va nel backup: in quel caso la risposta predefinita è no, ma con `--all` è compreso.

Alla fine riavvia, o esci e rientra scegliendo Hyprland.

**Aggiornare**: `git pull && ./install.sh`. I tuoi `~/.config/hypr/hyprland.lua` e `hyprland-gui.lua`, e le opzioni e i tasti di neovim, non vengono toccati.
**Disinstallare**: `./uninstall.sh` rimette la configurazione di prima; con `--packages` toglie anche i pacchetti aggiunti.

## Se il blocco schermo si chiude da solo

Hyprland lascia lo schermo bloccato e mostra il messaggio "the lockscreen app died". Le app restano aperte:

1. `Ctrl+Alt+F3` e accedi con utente e password;
2. scrivi `restart_lockscreen.sh`.

Lo script sblocca la sessione, riavvia la shell, esce da quel terminale e ti riporta al desktop.

## Se Hyprland non parte

GNOME è installato come secondo desktop, indipendente da questa configurazione.

- **Dalla schermata di login**: `F2`, o le frecce accanto a `session`, per passare da `hyprland` a `gnome`.
- **Se non parte nemmeno il login grafico** (che usa Hyprland): dopo pochi secondi compare un login testuale. `F3` sceglie il desktop.
- **Da un terminale** (`Ctrl+Alt+F3`): `gnome-session`.

Da GNOME 50 in poi esiste solo la sessione Wayland: GNOME copre i problemi di Hyprland o di questa configurazione,
non un driver grafico che non regge Wayland. Per quel caso serve un desktop X11, per esempio `sudo pacman -S xfce4 xorg-server xorg-xinit` e poi `startx /usr/bin/startxfce4`.

## La barra

| Dove | Cosa | Clic | Altro |
|---|---|---|---|
| Sinistra | logo | launcher | destro: barra laterale nucleus |
| | app in primo piano | tempo d'uso per app | |
| | workspace con le icone delle app aperte | va al workspace | destro: mappa · rotella: successivo/precedente |
| Centro | data, ora e meteo attuale | calendario, meteo, cronometro e timer | |
| Destra | timer e cronometro, se attivi | pausa | destro: azzera |
| | musica (se c'è) | pannello media; l'equalizzatore si apre dalla riga in fondo | destro: pausa |
| | pallini privacy (se serve) | | passaci sopra: quali app |
| | avvisi, in un riquadro: dischi e chiavette, CPU, GPU e RAM oltre la soglia (90%), da giallo a rosso | spazio su ogni disco, o consumi | spariscono quando torni sotto |
| | tazza | lo schermo resta acceso | |
| | campanella, gialla se ci sono notifiche non lette | notifiche | destro: non disturbare |
| | lingua della tastiera, se ce n'è più di una | elenco delle lingue | destro o rotella: la successiva |
| | rete | pannello con Wi-Fi, cavo e Bluetooth | si apre anche fermandoci il mouse, come le icone sotto |
| | traffico: freccia giù azzurra durante un download, freccia su ambra durante un upload, grigie a riposo | grafici di download e upload, processi che stanno usando la rete, con il PID | |
| | audio | volume, uscita, microfono, mixer con il volume di ogni app che sta suonando | rotella: volume · destro: muto |
| | temperatura: azzurro, ambra o rosso secondo il componente più vicino al suo limite | tutti i sensori, ventole e loro velocità | |
| | batteria con la percentuale scritta dentro, e spina se è collegata (sui PC senza batteria è piena e senza numero) | carica, tempo rimasto, watt, energia e salute della batteria, andamento della carica, profilo energetico, luminosità (se lo schermo si può regolare), consumi di CPU, GPU, RAM, disco e rete | |
| | spegnimento, sempre in fondo | blocca, sospendi, esci, riavvia, spegni | gli ultimi tre vanno tenuti premuti |

Pallini: **verde** microfono, **arancione** fotocamera, **blu** posizione, **viola** condivisione dello schermo.

Consumi: il pannello della batteria mostra solo quello che il PC comunica.

- **GPU**: AMD, Intel e NVIDIA (con `nvidia-smi`, dai driver proprietari). Se la scheda dedicata dorme compare `off`, e non viene svegliata per misurarla. Nelle macchine virtuali c'è `–`.
- **Watt**: a batteria c'è il consumo di tutto il PC. Quello della sola CPU è riservato a root per motivi di sicurezza (dalle sue variazioni si possono dedurre dati di altri programmi). Per vederlo, lo si apre al gruppo `wheel`:

  ```sh
  echo 'z /sys/devices/virtual/powercap/intel-rapl/intel-rapl:*/energy_uj 0440 root wheel -' | sudo tee /etc/tmpfiles.d/cpu-watts.conf
  sudo systemd-tmpfiles --create /etc/tmpfiles.d/cpu-watts.conf
  ```
- **Andamento della batteria**: si riempie da quando installi la shell, un punto ogni due minuti, fino a 24 ore.

Traffico: i grafici coprono gli ultimi 5 minuti. L'elenco dei programmi richiede il componente `nettraffic`: un piccolo servizio che fa girare `bandwhich` solo mentre il pannello è aperto, con un utente senza altri permessi. Passa alla barra nome, PID e velocità di ogni processo, mai il contenuto. Il PID è `–` quando la connessione si è già chiusa. Vale quindi per il traffico del momento, non per quello passato.

Notifiche: una notifica è letta quando ci passi sopra il mouse nel pannello, o con `Read all`.

Meteo: la città è quella del fuso orario. Si cambia in `SUPER+I` → Bar, o cliccando il nome nel pannello. Un clic su un giorno del calendario mostra il meteo di quel giorno: 16 giorni di previsioni, e il passato con la pioggia caduta.

Timer: nel pannello dell'orario, con i pulsanti o la rotella sul tempo. L'occhio lo mostra o nasconde nella barra. Alla fine arriva una notifica con un suono, anche in "non disturbare"; se nel frattempo il PC era spento, arriva al rientro. Da terminale: `quickshell ipc call timer start 10`.

Tastiera: l'installer aggiunge a quella del sistema il layout US (o quello italiano, se il sistema è già US). `SUPER+K` passa alla successiva. Le lingue sono in `kb_layout`, in `~/.config/hypr/hyprland.lua`.

## Acer Nitro: ventole e profili

Sviluppato per un **Nitro AN517-54**. Il driver del kernel (`acer_wmi`, dalla versione 6.19) sa già fare tutto, ma non riconosce questo modello: il componente `acer` lo attiva con un'opzione in `/etc/modprobe.d/bezel-acer.conf`. Non installa nessun modulo del kernel esterno.

- **Ventole** (pannello della temperatura): `Auto` decide il portatile, `Manual` una velocità per ventola dal 30%, `Max` al massimo.
- **Protezioni**: sopra 92 °C le ventole vanno al massimo anche in `Manual`, finché non si raffredda. Se il servizio si ferma, e a ogni avvio, si torna in `Auto`.
- **Profili** (pannello della batteria): `Saver`, `Balanced` e `Performance` cambiano anche il profilo del firmware, come NitroSense. A batteria il portatile può rifiutare `Performance`: in quel caso il pannello lo dice.

Per controllare dopo l'installazione:

```sh
cat /sys/firmware/acpi/platform_profile_choices   # i profili del firmware
grep . /sys/class/hwmon/hwmon*/pwm*_enable        # 2 = automatico
```

Se qualcosa non va: `sudo rm /etc/modprobe.d/bezel-acer.conf` e riavvia.

Su AN517-41, AN515-46, AN515-57 e AN515-58 altri proprietari confermano che gli stessi comandi funzionano; sugli altri Nitro e Predator l'installer avvisa che non è provato e di norma non lo attiva.

## Scorciatoie

`SUPER+H` le mostra tutte. Le principali:

| Tasti | |
|---|---|
| `SUPER+Spazio` | launcher (`=` calcoli, `>` comandi, `/` file, `?` web) |
| `SUPER+Tab` | panoramica: le finestre e le miniature dei workspace si trascinano da un workspace all'altro |
| `SUPER` da solo | mostra il desktop |
| `SUPER+1…0` / `SUPER+Shift+1…0` | vai al workspace / spostaci la finestra |
| `SUPER+T` / `E` / `B` | terminale / file / browser |
| `SUPER+D` / `M` / `Shift+N` | calendario e meteo / mappa dei workspace / notifiche |
| `SUPER+K` | lingua della tastiera |
| `SUPER+A` / `I` | barra laterale nucleus / impostazioni della shell |
| `SUPER+V` / `W` | appunti (per eliminare una voce trascinala verso destra, o `Shift+Canc`) / sfondo |
| `SUPER+Q` / `F` / `Z` | chiudi / massimizza / modalità focus |
| `SUPER+L` / `Esc` | blocca / esci |
| `Stamp` | screenshot |

Sul touchpad:

| Gesto | |
|---|---|
| 3 dita in su / in giù | apre / chiude la panoramica (`SUPER+Tab`) |
| 3 o 4 dita verso sinistra / destra | workspace successivo / precedente |
| 4 dita in verticale | scratchpad (`SUPER+S`) |
| `SUPER` + pizzico | ingrandisce lo schermo |

**Non trovi il cursore?** Scuoti il mouse: si ingrandisce finché non ti fermi. L'idea viene da [hypr-dynamic-cursors](https://github.com/VirtCode/hypr-dynamic-cursors), ma qui non serve il plugin. In `SUPER+I` → Miscellaneous si può spegnere, o scegliere per quanti secondi va scosso. Per la dimensione: `shakeSize = 3` in `~/.config/hypr/hyprland.lua`, dentro `setup({ … })`.

## Sfondi animati

Metti un video (`mp4`, `webm`, `mkv`, `mov`, `m4v`, `avi`) o una GIF in `~/Pictures/Wallpapers` e sceglilo con `SUPER+W`: le anteprime animate hanno il simbolo ▶. `aurora.mp4` è un esempio già pronto.

- L'audio non viene riprodotto. Schermata di blocco, login e colori usano un fotogramma del video.
- **Pausa automatica**: con lo schermo bloccato, dietro una finestra a schermo intero, a batteria e con il profilo `Saver`. In `SUPER+I` → Wallpapers si può togliere la pausa a batteria, o tenerlo fermo anche quando ci sono finestre aperte.
- **Consumi**: con la decodifica hardware il costo è basso. Su Intel serve `intel-media-driver`; senza, lavora la CPU. Bastano video a 1080p e 30 fps.
- È un programma separato dalla shell: se un video dà problemi resta l'immagine ferma, e barra e blocco schermo continuano a funzionare.

## Sfondi che seguono la giornata

Una cartella dentro `~/Pictures/Wallpapers` è uno sfondo che cambia con l'ora. Si sceglie con `SUPER+W`, dove ha il simbolo del sole. `mountains` è un esempio già pronto. L'orario di ogni immagine dipende dal suo nome:

| Nomi | Quando |
|---|---|
| `07-30.jpg`, `12-00.jpg`, `bosco_18-45.jpg` | da quell'ora in poi |
| `dawn`, `sunrise`, `morning`, `noon`, `afternoon`, `sunset`, `dusk`, `night` (anche solo alcuni) | secondo l'alba e il tramonto veri della città del meteo |
| qualsiasi altro nome, per esempio `1.jpg` … `8.jpg` | in ordine, dividendo la giornata in parti uguali da mezzanotte |

## Programmi inclusi

| | |
|---|---|
| Desktop | [Hyprland](https://github.com/hyprwm/Hyprland), [Quickshell](https://git.outfoxxed.me/quickshell/quickshell), [hypridle](https://github.com/hyprwm/hypridle), [hyprlock](https://github.com/hyprwm/hyprlock), [HyprMod](https://github.com/BlueManCZ/hyprmod), [GNOME](https://gitlab.gnome.org/GNOME/gnome-shell) di riserva |
| Login | [greetd](https://git.sr.ht/~kennylevinsen/greetd), [tuigreet](https://github.com/tuigreet/tuigreet) |
| Terminale | [kitty](https://github.com/kovidgoyal/kitty), [starship](https://starship.rs/), [fastfetch](https://github.com/fastfetch-cli/fastfetch), [LazyVim](https://www.lazyvim.org) su [neovim](https://neovim.io), [yazi](https://github.com/sxyazi/yazi), [btop](https://github.com/aristocratos/btop), [lazygit](https://github.com/jesseduffield/lazygit), [undo](https://github.com/edaywalid/undo), [usbtree](https://github.com/gnomeria/usbtree), [fd](https://github.com/sharkdp/fd), [ripgrep](https://github.com/BurntSushi/ripgrep) |
| Documenti e immagini | [zathura](https://pwmt.org/projects/zathura/), [imv](https://sr.ht/~exec64/imv/) |
| Sfondi e colori | [awww](https://codeberg.org/LGFae/awww), [matugen](https://github.com/InioX/matugen), [FFmpeg](https://ffmpeg.org), [ImageMagick](https://www.imagemagick.org/) |
| Schermate e appunti | [grim](https://gitlab.freedesktop.org/emersion/grim), [satty](https://github.com/gabm/satty), [cliphist](https://github.com/sentriz/cliphist), [wl-clipboard](https://github.com/bugaevc/wl-clipboard) |
| Dietro la barra | [PipeWire](https://pipewire.org), [NetworkManager](https://networkmanager.dev/), [BlueZ](http://www.bluez.org/), [UPower](https://upower.freedesktop.org), [power-profiles-daemon](https://gitlab.freedesktop.org/upower/power-profiles-daemon), [brightnessctl](https://github.com/Hummer12007/brightnessctl), [bandwhich](https://github.com/imsnif/bandwhich), [privacy-dots](https://github.com/alvaniss/privacy-dots), meteo di [Open-Meteo](https://open-meteo.com) |
| Aspetto | [adw-gtk3](https://github.com/lassekongo83/adw-gtk3), [Kvantum](https://github.com/tsujan/Kvantum), [Papirus](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme), [Capitaine Cursors](https://github.com/keeferrourke/capitaine-cursors), [Nerd Fonts](https://github.com/ryanoasis/nerd-fonts), [Inter](https://github.com/rsms/inter), [Material Symbols](https://github.com/google/material-design-icons) |

L'elenco completo dei pacchetti è in `packages/`.

- **Prompt** (starship): due righe, con utente, cartella e stato di git (`?` nuovi, `+` pronti, `!` modificati, `»` rinominati, `✘` eliminati, `$` da parte, `⇡⇣` commit da inviare o ricevere). Sotto l'output dei comandi che durano almeno 2 secondi compare `took 5s`, prima del nuovo prompt; a destra il codice d'errore e l'ora, tranne in bash, che non ha una parte destra. Si modifica in `~/.config/starship.toml`.
- **fastfetch**: il logo è quello grande da 120 colonne in su, quello piccolo nelle finestre più strette.
- **LazyVim**: `Spazio` mostra tutti i comandi. I tuoi plugin vanno in `~/.config/nvim/lua/plugins/`. Al primo avvio scarica ancora qualche strumento.

- **undo**: annulla quello che l'ultimo comando ha fatto ai file. `rm qualcosa`, poi `undo` su una riga a parte. `undo doctor` controlla che funzioni. Non vede i comandi lanciati con `sudo`.
- **usbtree**: albero dei dispositivi USB. `sudo usbtree` mostra anche la banda reale.
- **HyprMod**: impostazioni grafiche di Hyprland. Scrive solo in `~/.config/hypr/hyprland-gui.lua`, che vince sul tema.

Le versioni sono fissate, con sha256, in `packages/tools.txt` e `packages/hyprmod.txt`.

## Personalizzare

| Cosa | Dove |
|---|---|
| monitor, tastiera, app predefinite, tue scorciatoie | `~/.config/hypr/hyprland.lua` |
| barra: città del meteo, cosa mostrare, altezza, numero di workspace, soglie degli avvisi, apertura dei pannelli con un clic o al passaggio del mouse | `SUPER+I` → Bar |
| colori | `SUPER+I` → Appearance: schema fisso `bezel`, o generato dallo sfondo |
| launcher: dimensione, posizione, righe, motore di ricerca, anteprime delle immagini copiate | `SUPER+I` → Launcher |
| sfondi | immagini, video e GIF in `~/Pictures/Wallpapers`, poi `SUPER+W` |
| font e misure | `~/.config/quickshell/bezel/config/Theme.qml` |

```
config/hypr/                 Hyprland: aspetto, scorciatoie, regole, script
config/quickshell/           la shell
  config, services, modules  base nucleus; la barra è in modules/interface/bar
  bezel/                     launcher, lock screen, panoramica, widget, screenshot
  darci/                     pannelli che scendono dalla barra
  greeter/                   schermata di login
  live/                      riproduttore degli sfondi animati
config/nucleus-shell/        schema di colori
packages/                    elenchi dei pacchetti
system/                      servizi di sistema: traffico per programma, ventole
tools/                       sessione di prova separata
```

Per modificare il progetto, aggiungere funzioni e capire come è fatto: [`docs/MANUTENZIONE.md`](docs/MANUTENZIONE.md).

## Macchine virtuali

- Non comunicano temperature, ventole e uso della GPU, e non hanno il profilo `Perform`: quei pannelli lo dicono.
- **VMware**: con il suo driver 3D i programmi OpenGL perdono la connessione a Hyprland, shell compresa. `hypr/bezel/env.lua` riconosce VMware e fa disegnare alla CPU: funziona, ma le animazioni sono meno fluide che su un PC vero. Uno sfondo animato lì occupa più di due core, quindi si muove solo sul desktop vuoto.
- Non si sospendono e non spengono lo schermo da sole: una macchina virtuale sospesa resta nera e non si risveglia con mouse e tastiera.
- L'installer imposta la scala a 1 nelle macchine virtuali, dove quella automatica sbaglia.

## Licenza

AGPL-3.0. Provenienza e licenze di ogni parte: [`licenses/README.md`](licenses/README.md).
