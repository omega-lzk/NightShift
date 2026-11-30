# NightShift: Live Activity per la Night Shift

## Perché
L'utente vuole vedere nella Dynamic Island che la Night Shift è accesa. App solo per uso personale, installata con SideStore (account gratuito, iOS 26.6.1). La Night Shift la accende e spegne già la sua shortcut "SNS" (azione nativa "Imposta Night Shift", con un file di testo che ricorda lo stato on/off), lanciata dal Centro di Controllo.

## Obiettivi
- Live Activity nella Dynamic Island e nella schermata di blocco finché la Night Shift è accesa.
- Il tasto del Centro di Controllo resta quello già in uso (controllo nativo "Comandi"), per accendere e spegnere.

## Non obiettivi
- Nessun accesso diretto alla Night Shift: lo spike ha provato `CBBlueLightClient` e il servizio di sistema rifiuta la connessione (`ok=false`, `available=0`), anche dopo "Accendi". Esclusa.
- Nessuno spegnimento automatico né impostazione dell'ora: l'utente spegne a mano con lo stesso tasto (scelta sua; un'attesa di ore dentro una shortcut può essere interrotta da iOS).
- L'app non sa se la Night Shift è accesa: lo stato lo comunica la shortcut.
- Niente App Store, notifiche push, account a pagamento.

## Vincoli
- Una Live Activity dura al massimo 8 ore attiva: oltre, l'indicatore sparisce anche se la Night Shift resta accesa.
- Compilazione solo via GitHub Actions su runner macOS (repo pubblico), IPA non firmato che SideStore firma sul telefono. Da Linux non si può compilare né provare.

## Approcci considerati
1. **Azioni di Comandi + Live Activity (scelto).** L'app espone "Avvia Live Activity" e "Termina Live Activity"; la shortcut dell'utente le chiama nei due rami. Pro: semplice, nessuna API privata, nessuna attesa in background. Contro: l'utente aggiunge a mano due azioni nella shortcut.
2. **API privata** `CBBlueLightClient`: scartata, non funziona.
3. **Spegnimento automatico** (attesa nella shortcut o automazione a orario): scartato dall'utente.

## Design
- **App SwiftUI** minima: una schermata con una breve spiegazione e due pulsanti di prova (avvia/termina), utile per verificare la Live Activity senza la shortcut.
- **App Intents** visibili in Comandi: "Avvia Live Activity" e "Termina Live Activity". L'avvio è idempotente (se esiste già una attività non ne crea un'altra); la chiusura non dà errore se non c'è.
- **Estensione widget:** Live Activity con Dynamic Island compatta, estesa, minimale e schermata di blocco. Mostra "Night Shift attiva" e da quanto è accesa (`Text(timerInterval:)` dall'ora di avvio, che si aggiorna da solo).
- **Shortcut (a cura dell'utente):** nel ramo che accende, dopo "Imposta Night Shift: acceso", aggiungere "Avvia Live Activity"; nel ramo che spegne, aggiungere "Termina Live Activity".
- **Build:** XcodeGen + GitHub Actions come nello spike; lo spike (`Spike/`) viene rimosso.

## Rischi da verificare sul telefono
- L'azione "Avvia Live Activity" potrebbe aprire l'app per un istante.
- Se un intent non può avviare la Live Activity senza app in primo piano, l'azione imposta l'apertura dell'app.

## Lasciato al costruttore
Nomi dei target, bundle id, aspetto grafico della Live Activity, icona. Tecnologie: Swift, SwiftUI, ActivityKit, App Intents.
