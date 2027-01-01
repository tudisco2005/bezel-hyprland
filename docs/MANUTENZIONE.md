# Manutenzione di bezel-nucleus

Come è fatto, dove si configura ogni cosa e come modificarlo senza romperlo. Per installare e usare il desktop c'è il [README](../README.md).

- [In breve](#in-breve)
- [Come è composto](#come-è-composto)
- [Dove sono i file sul PC](#dove-sono-i-file-sul-pc)
- [Funzionalità: dove stanno e come si configurano](#funzionalità-dove-stanno-e-come-si-configurano)
- [Impostazioni della shell](#impostazioni-della-shell)
- [Comandi da terminale (IPC)](#comandi-da-terminale-ipc)
- [Ricette per le modifiche più comuni](#ricette-per-le-modifiche-più-comuni)
- [Provare una modifica](#provare-una-modifica)
- [Installer](#installer)
- [Aggiornamenti periodici](#aggiornamenti-periodici)
- [Se qualcosa non va](#se-qualcosa-non-va)
- [Trappole già incontrate](#trappole-già-incontrate)
- [Potenziali ottimizzazioni](#potenziali-ottimizzazioni)

## In breve

La repo è la sorgente, `~/.config` è la copia installata. Si modifica **la repo**, si prova, si installa:

```sh
tools/test-session.sh up        # prova in una sessione separata
./install.sh --yes              # copia in ~/.config e riavvia la shell
git commit -am "cosa è cambiato"
```

Quello che modifichi direttamente in `~/.config/quickshell` e `~/.config/hypr/bezel` viene sovrascritto alla prossima installazione. Restano tuoi, e non vengono mai toccati dopo la prima volta:

- `~/.config/hypr/hyprland.lua` (monitor, tastiera, app predefinite, tue scorciatoie)
- `~/.config/hypr/hyprland-gui.lua` (scritto da HyprMod)
- `~/.config/nvim/lua/config/{options,keymaps,autocmds}.lua`, e ogni file che aggiungi in `lua/plugins/`
- le impostazioni fatte da `SUPER+I`

Convenzioni: commenti nel codice e testi dell'interfaccia in inglese, documentazione in italiano. Ogni file QML e ogni script comincia con un commento che dice a cosa serve: è il primo posto dove guardare.

## Come è composto

| Parte | Programma | Nella repo |
|---|---|---|
| Finestre, scorciatoie, gesti, animazioni | Hyprland (configurazione in Lua, serve la 0.56 o più nuova) | `config/hypr/` |
| Barra, pannelli, launcher, blocco schermo, notifiche, impostazioni | Quickshell (QML) | `config/quickshell/` |
| Schermata di login | greetd + Quickshell | `config/quickshell/greeter/` |
| Sfondi | awww, e un piccolo Quickshell a parte per i video | `config/hypr/scripts/wallpaper.sh`, `config/quickshell/live/` |
| Servizi di sistema | systemd | `system/` |
| App a tema | kitty, yazi, btop, neovim… | `config/<app>/` |

`config/quickshell/` unisce tre progetti, ognuno con il suo prefisso negli `import`:

| Cartella | `import` | Cosa contiene |
|---|---|---|
| `config`, `services`, `modules`, `plugins`, `scripts` | `qs.config`, `qs.services`, `qs.modules…` | la base nucleus-shell: impostazioni salvate, colori, finestra delle Impostazioni, barra laterale, dock, plugin. **La barra è in `modules/interface/bar/`** |
| `bezel/` | `qs.bezel.…` | launcher, panoramica, blocco schermo, widget, screenshot, richiesta della password |
| `darci/` | `qs.darci.…` | i pannelli che scendono dalla barra e i servizi che li alimentano |

In ogni parte: `services/` raccoglie i dati (oggetti unici, `pragma Singleton`), `panels/` o `modules/` li disegna, `components/` o `common/` sono i pezzi riutilizzabili.

`shell.qml` avvia tutto. I moduli principali passano da `services/Contracts.qml`: un plugin può sostituirne uno intero.

**Colori e misure.** I colori vengono dallo schema (`config/nucleus-shell/colorschemes/bezel-dark.json`):

```
schema → ~/.config/nucleus-shell/config/colors.json → MaterialColors.qml → bezel/config/Base.qml
       → bezel/config/Theme.qml (misure, font) → darci/common/Theme.qml (pannelli e barra)
```

Cambiando lo schema cambia tutta la shell. Fanno eccezione, perché non leggono lo schema: la schermata di login (`greeter/Base.qml`), i bordi delle finestre (`hypr/bezel/look.lua`) e le app, che hanno i colori nei propri file (kitty, starship, btop, neovim…).

## Dove sono i file sul PC

| Percorso | Cosa | Se lo cancelli |
|---|---|---|
| `~/.config/quickshell/`, `~/.config/hypr/` | copia installata | si rimette con `./install.sh` |
| `~/.config/nucleus-shell/config/configuration.json` | impostazioni di `SUPER+I` | tornano quelle predefinite |
| `~/.config/nucleus-shell/config/colors.json` | colori attivi | riscritto con quelli predefiniti |
| `~/.local/state/quickshell/by-shell/<id>/state.json` | città del meteo, timer, cronometro, equalizzatore, non disturbare | si azzerano |
| … `usage.json`, `battery-history.json` | tempo d'uso delle app, andamento della batteria | si riparte da zero |
| `~/.local/state/quickshell/launches.json` | app più usate nel launcher | si riparte da zero |
| `~/.local/state/wallpaper*` | sfondo attivo, video, cartella del giorno, alba e tramonto | si risceglie lo sfondo |
| `~/.cache/wallpaper/` | copia sfocata per il blocco, anteprime dei video e delle cartelle | si rifà da sola |
| `~/.cache/cliphist/` | cronologia degli appunti | si svuota |
| `$XDG_RUNTIME_DIR/bezel-clip/` | miniature degli appunti, solo in memoria | si rifanno |
| `~/.local/state/bezel-nucleus/` | **registro dell'installer e backup di prima** | `uninstall.sh` non può più ripristinare |
| `/etc/quickshell-greeter/`, `/var/lib/quickshell-greeter/` | schermata di login e suo sfondo | `./install.sh --greeter` |
| `/usr/local/lib/bezel-nucleus/` | i due servizi di sistema | `./install.sh` |
| `/etc/modprobe.d/bezel-acer.conf` | opzione del driver sugli Acer | `./install.sh` |

`<id>` dipende dal percorso della shell: avviata da un'altra cartella ha uno stato a parte.

## Funzionalità: dove stanno e come si configurano

I percorsi senza altra indicazione partono da `config/quickshell/`. "Bar", "Launcher" e simili sono le pagine di `SUPER+I`.

### Barra

| Cosa | Codice | Come si configura |
|---|---|---|
| Struttura, ordine, orario al centro | `modules/interface/bar/TopBar.qml` | nel codice |
| Icone a destra e loro ordine | `modules/interface/bar/StatusRow.qml` | Bar: quali mostrare (`bar.modules.show.*`, `bar.modules.statusIcons.*`) |
| Altezza; icone e testi la seguono | `darci/common/Theme.qml`, funzione `bar()`: le misure sono scritte per un'altezza di 36 | Bar → Height (`bar.density`, 38) |
| Workspace con le icone | `modules/interface/bar/WorkspaceStrip.qml` | Bar; il numero di workspace è anche in `hypr/bezel/init.lua` (`workspaces`) |
| Cornice intorno allo schermo | `modules/interface/bar/Frame.qml` | `bezel/config/Theme.qml`: `frame` (basso, 4), `frameSide` (lati, 4), `frameRadius` (11) |
| Pannelli che scendono | `darci/common/Drop.qml` (finestra), `Panels.qml` (quale è aperto) | Bar → Open the panels with (`bar.openOnHover`, di base un clic) |
| Linea del volume e della luminosità | `darci/bar/Waterline.qml` | nel codice |
| Lingua della tastiera | `darci/services/KeyLayout.qml`, `panels/KeyboardPanel.qml` | `kb_layout` in `hyprland.lua` |
| Pallini privacy | `services/Privacy.qml`, `scripts/privacy/privacy_dots.sh` | Bar → Privacy dots |
| Avvisi disco, CPU, GPU, RAM | `darci/services/Alerts.qml`, `Disks.qml` | Bar → Alerts (`bar.alerts.*`, 100 = mai) |

### Pannelli

| Pannello | Disegno (`darci/panels/`) | Dati (`darci/services/`) |
|---|---|---|
| Calendario, orario, meteo | `TimePanel`, `WeatherColumn`, `WeatherDial` | `Weather`: open-meteo.com, senza chiave, 16 giorni; per i giorni passati oltre due mesi usa l'archivio |
| Timer | `TimerRow` | `Countdown`: salva l'ora in cui suona, quindi regge riavvii e sospensione |
| Notifiche | `NotificationPanel`, `NotificationCard`, `NotificationPopups` | `Notifications`: è lei il server delle notifiche, non servono dunst o swaync |
| Batteria, profili, consumi | `BatteryPanel`, `BatteryChart`, `Ridge` | `Battery`, `BatteryHistory`, `PowerStats` con `darci/scripts/power-stats.py` |
| Temperature e ventole | `HeatPanel` | `Heat` con `sensors.py`; le ventole con `system/bezel-fans` |
| Traffico | `TrafficPanel`, `TrafficChart` | `NetTraffic`; i programmi con `system/bezel-nettraffic` |
| Rete e Bluetooth | `NetworkPanel` | `Connectivity` |
| Volume e mixer | `AudioPanel` | `Audio`, `Mixer` |
| Musica ed equalizzatore | `MediaPanel`, `Faders` | `Media`, `Equalizer` con `equalizer.conf`, `Spectrum` |
| Tempo d'uso | `UsagePanel` | `Usage` |
| Mappa dei workspace | `MapPanel` | `Workspaces` |
| Dischi | `DiskPanel` | `Disks` |
| Sessione | `SessionPanel` | `hypr/scripts/session.sh`: chiede alle finestre di chiudersi e aspetta |

Le soglie della batteria (avviso 25%, critico 12%, risparmio automatico 20%) sono in `bezel/config/Config.qml`.

### Launcher, panoramica e resto

| Cosa | Codice | Come si configura |
|---|---|---|
| Launcher | `bezel/modules/shell/Launcher.qml` (logica), `LauncherPanel.qml` (aspetto) | Launcher (`launcher.*`): dimensione, posizione, righe, motore di ricerca… |
| Ordine delle app | `bezel/services/Apps.qml`: il punteggio di ogni app si dimezza ogni due settimane | Launcher → Most used first |
| Appunti | `bezel/services/Clip.qml`; salvataggio `hypr/scripts/clipboard.sh`; miniature `bezel/scripts/clip-thumbs.sh` | Launcher → Small pictures; 200 voci al massimo, in `clipboard.sh` |
| Panoramica `SUPER+Tab` | `bezel/modules/shell/Overview.qml`; le immagini delle finestre le prende `Ui.openOverview()` | nel codice |
| Screenshot | `bezel/services/Shot.qml`, `modules/shell/Screenshot.qml` | nel codice |
| Blocco schermo | `bezel/modules/lock/` | nel codice; `hyprlock.conf` è la riserva se la shell non risponde |
| Widget sul desktop | `bezel/modules/shell/DesktopLayer.qml`, `DesktopWidgets.qml` | nel codice |
| Richiesta della password di amministratore | `bezel/services/Polkit.qml`, `PolkitDialog.qml` | – |
| Dock, spento di norma | `modules/interface/dock/` | Dock → Show the dock |
| Impostazioni | `modules/interface/settings/` | – |

### Sfondi

Tutto passa da `config/hypr/scripts/wallpaper.sh`, che in testa elenca i comandi. Lo sfondo attivo è sempre il collegamento `~/.local/state/wallpaper`.

| Tipo | Chi lo gestisce |
|---|---|
| Immagine | `awww` |
| Video e GIF | `darci/services/LiveWallpaper.qml` decide quando può muoversi, `live/shell.qml` lo riproduce come programma separato |
| Cartella che segue la giornata | `darci/services/DayWallpaper.qml` chiama `wallpaper.sh day` quando tocca alla prossima immagine; gli orari delle fasi sono nella funzione `schedule` |

### Hyprland

| File in `config/hypr/` | Cosa |
|---|---|
| `bezel/binds.lua` | tutte le scorciatoie; la descrizione di ognuna compare in `SUPER+H` |
| `bezel/look.lua` | spazi, bordi, arrotondamento, oscuramento delle finestre non attive, sfocatura, animazioni |
| `bezel/input.lua` | touchpad e gesti |
| `bezel/shake.lua` | scuotendo il mouse il cursore si ingrandisce; interruttore e secondi in Miscellaneous (`misc.shakeToFind`, `misc.shakeSeconds`), altre soglie in testa al file, `scripts/cursor.sh` cambia la dimensione |
| `bezel/rules.lua` | regole per finestre particolari |
| `bezel/autostart.lua` | programmi avviati con la sessione |
| `bezel/env.lua` | variabili d'ambiente, compresa la correzione per VMware |
| `hypridle.conf` | inattività: oscura a 2,5 min, blocca a 5, spegne lo schermo a 5,5, sospende a 30 |
| `scripts/` | volume e luminosità, sessione, sfondi, inattività, appunti |

Valori che si ritoccano spesso, tutti in `look.lua`: `gaps_in` (tra le finestre), `gaps_out` (verso la cornice), `border_size` e `col`, `rounding`, `dim_strength`. `rounding` deve restare uguale a `frameRadius` in `bezel/config/Theme.qml`, altrimenti il bordo della finestra non segue più la cornice negli angoli.

### Servizi di sistema

Partono solo quando la shell apre il loro socket, accessibile al solo tuo utente.

| Servizio | Cosa fa | Protezioni |
|---|---|---|
| `bezel-nettraffic` | dice quale programma usa la rete, tramite `bandwhich`, mentre il pannello è aperto | utente temporaneo, non root; passa nome, PID e byte, mai il contenuto |
| `bezel-fans` | regola le ventole degli Acer | root; minimo 30%, massimo automatico sopra 92 °C, torna ad `Auto` quando finisce, anche per un errore |

Nelle modifiche a `bezel-fans` quelle tre protezioni vanno mantenute: sono ciò che evita di surriscaldare il portatile.

### Terminale

| Cosa | File |
|---|---|
| Prompt | `config/starship.toml` |
| Riepilogo all'apertura | `config/fastfetch/config.jsonc`; la scelta tra logo grande e piccolo (soglia 120 colonne) è la funzione che `install.sh` aggiunge alle shell |
| kitty | `config/kitty/kitty.conf`, colori in `theme.conf` |
| neovim | `config/nvim/`: LazyVim, colori in `lua/plugins/bezel-theme.lua` |

Le righe aggiunte a `~/.bashrc`, `~/.zshrc` e `config.fish` finiscono con `# bezel-nucleus: …`: così l'installer non le ripete e `uninstall.sh` le ritrova.

## Impostazioni della shell

Ogni impostazione è dichiarata con il suo valore predefinito in `config/quickshell/config/Config.qml` e salvata in `configuration.json`. Nel codice si legge `Config.runtime.bar.density` e si scrive `Config.updateKey("bar.density", 40)`.

Dentro `bezel/` esiste anche un altro `Config` (`qs.bezel.config`), con i valori fissi. Lì le impostazioni salvate si leggono con `import qs.config as Nucleus` e `Nucleus.Config.runtime`.

Cambiare un valore predefinito vale solo per le nuove installazioni: chi ha già il file salvato tiene il suo.

Alcune voci arrivano da nucleus-shell e vanno lasciate come sono:

- senza effetto: `bar.modules.systemUsage`, `overlays`, `launcher.layout`, `launcher.fuzzySearchEnabled`, `misc.pfp`, `hacks`;
- non cambiano la barra, che è sempre in alto, ma le leggono ancora il dock e la barra laterale: `bar.position`, `bar.floating`, `bar.merged`, `bar.gothCorners`.

## Comandi da terminale (IPC)

`quickshell ipc show` li elenca tutti. Si possono usare in una scorciatoia o in uno script:

```sh
quickshell ipc call panel toggle time        # usage map audio media keyboard disk network traffic heat battery notifications power
quickshell ipc call shell launcher clipboard # apps clipboard wallpapers keys
quickshell ipc call shell search "=12*7"
quickshell ipc call shell overview toggle    # open close
quickshell ipc call shell screenshot         # anche: lock, dnd, close, media next|prev|toggle
quickshell ipc call timer start 10           # toggle, stop
quickshell ipc call settings open Launcher
quickshell ipc call sidebarLeft toggle
```

## Ricette per le modifiche più comuni

**Una scorciatoia.** Solo per te: in fondo a `~/.config/hypr/hyprland.lua`. Per tutti: in `bezel/binds.lua`, con la descrizione.

```lua
bind(mainMod .. " + Y", hl.dsp.exec_cmd("firefox"), "Firefox")
```

**Un'impostazione.**
1. Dichiarala in `config/Config.qml`, nel gruppo giusto: `property bool clock24: true`.
2. Usala: `Config.runtime.bar.clock24`.
3. Mostrala nella pagina in `modules/interface/settings/`:

   ```qml
   StyledSwitchOption { title: "24 hours"; description: "…"; prefField: "bar.clock24" }
   NumberStepper { label: "Size"; description: "…"; prefField: "launcher.size"; minimum: 70; maximum: 160; step: 5 }
   ```

**Una pagina delle Impostazioni.** Crea il file in `settings/` (un `ContentMenu` con dei `ContentCard`; `LauncherConfig.qml` è un buon esempio), poi in `Settings.qml` aggiungi la voce a `menuModel` e un `LazyPage` in fondo. `page` è la posizione nell'elenco dei `LazyPage`, quindi non inserirne in mezzo.

**Un'icona con il suo pannello.**
1. Dati: `darci/services/Cosa.qml`, con `pragma Singleton`.
2. Pannello: `darci/panels/CosaPanel.qml`, di solito un `ColumnLayout` con una larghezza fissa.
3. Icona in `StatusRow.qml`:

   ```qml
   PanelItem {
       name: "cosa"
       Glyph { height: parent.height; font.pixelSize: Theme.bar(15); text: "󰋼" }
   }
   ```
4. Pannello in `TopBar.qml`:

   ```qml
   Drop { name: "cosa"; bar: bar; side: Qt.AlignRight; content: Component { CosaPanel {} } }
   ```

Nella barra le misure vanno scritte con `Theme.bar(n)`, altrimenti non seguono l'altezza. Un servizio che misura qualcosa deve lavorare solo mentre qualcuno guarda: `PowerStats.qml` mostra come.

**Un servizio sempre attivo**, anche se nessun pannello lo usa: va aggiunto alla lista `running` in `shell.qml`.

**Un componente dell'installer.** In `lib/common.sh`: il nome in `COMPONENTS` e una riga in `component_paths`, `component_desc` ed eventualmente `component_default`. I pacchetti vanno in `packages/extras.txt`. Se fa altro oltre a copiare file, aggiungi la sua parte a `install.sh` **e il contrario a `uninstall.sh`**.

**Un file che l'utente può modificare**: aggiungilo a `USER_FILES` in `lib/common.sh`, così gli aggiornamenti non lo toccano.

**Uno schema di colori**: un altro JSON in `config/nucleus-shell/colorschemes/`, con gli stessi nomi di `bezel-dark.json`. Poi `SUPER+I` → Appearance.

## Provare una modifica

`tools/test-session.sh` avvia un secondo Hyprland su uno schermo invisibile, con home, impostazioni e notifiche proprie. Usa i file della repo, non quelli installati. Servono `mutter` (arriva con GNOME), `gcc` e `wayland-scanner`.

```sh
tools/test-session.sh up
tools/test-session.sh run 'win firefox; press "SUPER + Z"; sleep 1; shot focus; warn'
tools/test-session.sh run 'ipc panel toggle audio; sleep 1; pointer to 960 800 click; shot dopo'
tools/test-session.sh reload      # dopo aver modificato quickshell/
tools/test-session.sh down
```

Gli screenshot finiscono in `/tmp/bezel-test/`. Non sono separati l'audio, la rete e le miniature degli appunti.

Lì dentro non ci sono tastiere né touchpad: `press` esegue l'azione della scorciatoia, i gesti si provano sul PC vero. Non usare `wtype` o simili nella sessione vera: i tasti finti possono diventare scorciatoie, compresa quella per uscire.

Prima di un commit:

1. `bash -n install.sh uninstall.sh lib/common.sh config/hypr/scripts/*.sh`
2. `up` deve dire `configuration errors: []` e `deprecated: [all good!]`
3. aprire ciò che è cambiato, e anche **passare da un pannello all'altro**
4. se hai toccato l'installer, provalo in una home separata, mai nella tua:

   ```sh
   T=$(mktemp -d); mkdir -p $T/bin $T/home
   for c in hyprctl pkill pgrep systemctl sudo gsettings quickshell nvim; do printf '#!/bin/sh\nexit 0\n' > $T/bin/$c; chmod +x $T/bin/$c; done
   env -i HOME=$T/home USER=$USER SHELL=/bin/fish PATH=$T/bin:/usr/bin ./install.sh --all --no-packages --yes
   env -i HOME=$T/home USER=$USER SHELL=/bin/fish PATH=$T/bin:/usr/bin ./uninstall.sh --yes
   ```

   I comandi finti servono: senza, `install.sh` riavvierebbe la tua shell e scaricherebbe i plugin di neovim.

## Installer

| File | Ruolo |
|---|---|
| `install.sh` | prima installazione e aggiornamento; le opzioni sono in testa al file |
| `uninstall.sh` | toglie tutto e ripristina quello che c'era |
| `lib/common.sh` | elenco dei componenti e funzioni comuni |
| `packages/core.txt`, `extras.txt` | pacchetti di Arch, sempre o per componente |
| `packages/tools.txt`, `hyprmod.txt` | programmi fuori dai repository, con versione e sha256 fissati |

In `~/.local/state/bezel-nucleus/` il file `manifest` elenca ciò che è stato installato e `backup/` contiene i file di prima.

- Un file viene salvato nel backup solo la prima volta che l'installer lo sostituisce.
- Le cartelle in `OWNED_DIRS` (`quickshell`, `hypr/bezel`…) appartengono al tema: i file tolti dalla repo spariscono anche da lì.
- I segnaposto `@HOME@`, `@CONFIG@`, `@SCALE@`, `@KB_LAYOUT@`, `@KB_VARIANT@` vengono riempiti durante la copia.
- Con lo schermo bloccato la shell non viene riavviata, perché è lei a disegnare il blocco.
- La schermata di login è una copia a parte: dopo aver cambiato `greeter/`, `LockView.qml` o i componenti di bezel serve `./install.sh` per aggiornarla.

## Aggiornamenti periodici

**Sistema** (`sudo pacman -Syu`). Le parti che possono rompersi sono Hyprland e Quickshell, che cambiano spesso. Dopo un loro aggiornamento:

```sh
hyprctl configerrors          # deve essere vuoto
hyprctl deprecated-config     # "all good!": altrimenti dice cosa usare al posto di cosa
quickshell log | grep -E 'WARN|ERROR'
```

I nomi validi della configurazione Lua sono in `/usr/share/hypr/stubs/hl.meta.lua`.

L'avviso `Quickshell was built against Qt … but the system has updated` è normale dopo un aggiornamento di Qt: sparisce quando Arch ricompila il pacchetto. Se la shell va in crash, è il primo sospetto.

**undo, usbtree, HyprMod**: cambia versione, indirizzo e sha256 in `packages/tools.txt` e `hyprmod.txt`, poi `./install.sh`.

**LazyVim**: si aggiorna da solo dentro neovim (`Spazio` `l`).

**Progetti di origine.** I commit di partenza sono in [`licenses/README.md`](../licenses/README.md). I file sono stati modificati, quindi non si aggiornano per copia: si guarda cosa è cambiato a monte e si riporta a mano ciò che serve. Fa eccezione `privacy_dots.sh`, che è identico all'originale.

## Se qualcosa non va

| Problema | Cosa fare |
|---|---|
| La barra è sparita | `hyprctl dispatch 'hl.dsp.exec_cmd("quickshell")'`, poi `quickshell log` |
| La shell non parte | lancia `quickshell` da un terminale: indica file e riga |
| Errore nella configurazione di Hyprland | `hyprctl configerrors`, correggi, `hyprctl reload` |
| Hyprland non parte | dal login scegli GNOME (`F2`), vedi il README |
| "The lockscreen app died", o schermo bloccato senza il campo della password | `Ctrl+Alt+F3`, accedi e lancia `restart_lockscreen.sh`: sblocca, riavvia la shell e torna al desktop |
| Impostazioni incoerenti | sposta altrove `configuration.json` e riavvia la shell |
| Niente elenco dei programmi nel traffico | `systemctl status bezel-nettraffic.socket` |
| Niente ventole | vedi "Acer Nitro" nel README; `systemctl status bezel-fans.socket` |
| La shell consuma troppo | `config/quickshell/scripts/system/perf-report.sh 10` |
| Tornare a una versione precedente | `git log --oneline`, `git checkout <commit>`, `./install.sh --yes`, poi `git checkout -` |

In VMware la shell occupa circa 1 GB di RAM, perché la grafica la disegna la CPU: la parte sua è circa 190 MB.

## Trappole già incontrate

- **Servizi che non partono.** Un `Singleton` nasce solo quando qualcuno lo legge, e il motore QML scarta le letture senza effetto. Per questo `shell.qml` fa una chiamata vera su ogni elemento di `running`.
- **Pannelli che si chiudono da soli.** Hyprland dà la "presa" del mouse a una finestra per volta. `Drop.qml` la chiede 120 ms dopo l'apertura: senza quell'attesa, aprendo un pannello mentre se ne chiude un altro si chiudono entrambi.
- **Testo copiato o titoli che sembrano vuoti.** `Text` interpreta l'HTML. `Txt.qml` usa `Text.PlainText`: fallo anche per altri testi che arrivano da fuori.
- **Icone piene con dei buchi.** Le forme di Material Symbols si sovrappongono: la versione piena va disegnata con `Text.CurveRendering`, come fa `MIcon.qml`.
- **Un elemento trascinato non riceve più la rotella**, perché esce da sotto il puntatore. Il gesto va gestito dal contenitore, come nella lista degli appunti.
- **`??=` in QML non esiste**, e `top`, `left` e simili sono nomi riservati negli elementi.
- **Animazioni continue** ridisegnano la finestra a ogni fotogramma. Quella della musica fa 10 passi al secondo per questo. Girano anche in una finestra chiusa, se questa resta `visible`.
- **Macchine virtuali.** Una VM sospesa non si risveglia con mouse e tastiera: `idle.sh` lì non spegne né sospende. Con il driver 3D di VMware i programmi OpenGL cadono: `env.lua` fa disegnare alla CPU.
- **zsh su CachyOS** avvia powerlevel10k: la riga del prompt lo spegne prima di avviare starship.
- **Timer Lua di Hyprland**: `set_timeout` chiamato da dentro il timer non ha effetto. `shake.lua` ne usa due, e accende quello veloce solo quando serve.
- **`hyprctl setcursor` ferma Hyprland** mentre carica il tema: 170 ms a 128 px. `cursor.sh` usa un tema ridotto a poche forme, che ne richiede 6.
- **hyprlock in VMware** si chiude appena parte se l'immagine per la dissolvenza passa dalla GPU: per questo `hyprlock.conf` ha `screencopy_mode = 1`.
- **Copiare un'immagine dal browser** mette negli appunti anche l'HTML: `clipboard.sh` lo scarta.

## Potenziali ottimizzazioni

Misurate sulla VM a gennaio 2027 e **non applicate**. Per rifare le misure: `config/quickshell/scripts/system/perf-report.sh 15`.

### Cornice con una finestra sola: circa 290 MB in meno

`modules/interface/bar/Frame.qml` disegna la cornice con 5 finestre sottili. Ogni finestra costa memoria propria, anche se è larga 4 pixel: sulla VM circa 60 MB. Sull'Acer, dove disegna la scheda grafica, il risparmio sarà probabilmente minore: va misurato lì.

| | Oggi | Cornice unica |
|---|---|---|
| RAM della shell | 685 MB | 396 MB |
| Finestre della shell | 7 | 3 |

Posizione delle app e schermata risultavano uguali. Servono due modifiche insieme:

1. In `Frame.qml`, al posto delle cinque `Strip {…}`:

   ```qml
   Strip {
       anchors { left: true; right: true; top: true; bottom: true }
       exclusionMode: ExclusionMode.Ignore
       margins.top: Theme.size.barHeight
       Rectangle { width: root.side; height: parent.height; color: Theme.m.barGlass }
       Rectangle { x: parent.width - root.side; width: root.side; height: parent.height; color: Theme.m.barGlass }
       Rectangle { y: parent.height - root.t; width: parent.width; height: root.t; color: Theme.m.barGlass }
       Fillet { x: root.side; y: 0; r: root.r; corner: "tl"; color: Theme.m.barGlass }
       Fillet { x: parent.width - root.side - root.r; y: 0; r: root.r; corner: "tr"; color: Theme.m.barGlass }
       Fillet { x: root.side; y: parent.height - root.t - root.r; r: root.r; corner: "bl"; color: Theme.m.barGlass }
       Fillet { x: parent.width - root.side - root.r; y: parent.height - root.t - root.r; r: root.r; corner: "br"; color: Theme.m.barGlass }
   }
   ```
2. In `hypr/bezel/look.lua` lo spazio che prima riservavano le finestre: `gaps_out = { top = 1, right = 4, bottom = 4, left = 4 }`. Da quel momento va tenuto uguale a `frameSide` (lati) e `frame` (basso) in `bezel/config/Theme.qml`.

Da controllare prima di adottarla: pannelli, notifiche, schermo intero, finestra massimizzata (`SUPER+F`), blocco schermo, due monitor.

### Non conviene

| Idea | Perché |
|---|---|
| CPU a riposo | la shell è già a circa l'1% di un core |
| Pannelli batteria e rete | circa 20% di un core, ma solo mentre sono aperti, e probabilmente per le animazioni dei valori |
| `MALLOC_ARENA_MAX`, `MALLOC_TRIM_THRESHOLD_`, `QSG_RENDER_LOOP=basic` | provate: nessuna differenza di memoria |
| Togliere dock e altre parti di nucleus non usate | si caricano solo quando servono: meno codice, ma quasi la stessa RAM |
