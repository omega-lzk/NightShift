# NightShift: Live Activity e spegnimento programmato

## Perché
L'utente vuole vedere nella Dynamic Island che la Night Shift è accesa e poter scegliere, dentro l'app, a che ora si spegne la mattina dopo. L'app è solo per uso personale, installata con SideStore (account gratuito, iOS 26.6.1).

## Obiettivi
- Impostare nell'app l'orario di spegnimento ("Disattiva automaticamente"); se l'ora è già passata, vale per la mattina dopo.
- Live Activity nella Dynamic Island e nella schermata di blocco, con conto alla rovescia fino a quell'ora, finché la Night Shift è accesa.
- Tasto nel Centro di Controllo per accendere.

## Non obiettivi
- Nessun accesso diretto alla Night Shift: lo spike ha provato `CBBlueLightClient` e il servizio di sistema rifiuta la connessione (`ok=false`, `available=0`), probabilmente per mancanza di permessi privati non ottenibili con SideStore.
- L'app non può sapere se la Night Shift è accesa: lo stato lo comunica la shortcut.
- Niente App Store, niente notifiche push, niente account a pagamento.

## Vincoli
- Una Live Activity dura al massimo 8 ore attiva.
- Un'app non può programmare Automazioni di Comandi né svegliarsi a un'ora precisa in background.
- Compilazione solo via GitHub Actions su runner macOS (repo pubblico), IPA non firmato che SideStore firma sul telefono. Da Linux non si può compilare né provare.

## Approcci considerati
1. **Shortcut come ponte (scelto).** L'app espone azioni di Comandi; l'utente le affianca alla sua azione nativa "Imposta Night Shift". Pro: l'unica strada che accende davvero la Night Shift senza API privata. Contro: l'utente costruisce due shortcut a mano.
2. **API privata** `CBBlueLightClient`: scartata, non funziona (vedi sopra).
3. **Solo Live Activity con promemoria, senza toccare la Night Shift:** scartata, meno di quello che serve.

## Design
- **App SwiftUI**, una schermata: selettore dell'ora "Disattiva automaticamente" (salvato in App Group / UserDefaults), pulsante di prova.
- **Azioni di Comandi (App Intents):**
  - "Avvia Live Activity": legge l'ora salvata, calcola la prossima occorrenza (oggi se futura, altrimenti domani), avvia la Live Activity e restituisce i secondi mancanti.
  - "Termina Live Activity": chiude l'attività.
- **Estensione widget:** Live Activity (Dynamic Island compatta, estesa, minimale, schermata di blocco) con `Text(timerInterval:)`, che si aggiorna da solo senza che l'app giri.
- **Shortcut di accensione (a cura dell'utente):** Imposta Night Shift acceso → Avvia Live Activity → Attendi (secondi restituiti) → Imposta Night Shift spento → Termina Live Activity.
- **Centro di Controllo:** controllo nativo "Comandi" di iOS 18+ che lancia la shortcut; nessun controllo proprio.
- **Piano B per lo spegnimento:** se "Attendi" viene interrotto da iOS durante la notte, si usa un'Automazione a orario in Comandi che esegue spegni + Termina; in quel caso l'ora va tenuta uguale nell'app e nell'automazione.

## Rischi da verificare sul telefono
- L'azione "Avvia Live Activity" potrebbe aprire l'app per un istante.
- Una shortcut con "Attendi" di molte ore potrebbe essere terminata da iOS: è la prima cosa da provare.
- La Live Activity sparisce dopo 8 ore se lo spegnimento è più lontano.

## Lasciato al costruttore
Nomi dei target, bundle id, aspetto grafico della Live Activity, icona. Tecnologie: Swift, SwiftUI, ActivityKit, App Intents, XcodeGen (già nello spike).
