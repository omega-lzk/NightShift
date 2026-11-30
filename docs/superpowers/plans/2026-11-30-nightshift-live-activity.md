# NightShift Live Activity: piano di implementazione

> **Per chi esegue:** SOTTO-SKILL OBBLIGATORIA: usare superpowers:subagent-driven-development (consigliata) o superpowers:executing-plans per eseguire il piano task per task. I passi usano la sintassi a checkbox (`- [ ]`).

**Obiettivo:** app iOS che espone due azioni di Comandi ("Avvia Live Activity", "Termina Live Activity") e mostra la Live Activity "Night Shift attiva" nella Dynamic Island e nella schermata di blocco.

**Architettura:** app SwiftUI + estensione widget (Live Activity) generate con XcodeGen. Un tipo condiviso `NightShiftAttributes` descrive l'attività; `ActivityController` (solo app) la avvia e la chiude; due App Intents la espongono a Comandi. Nessuno stato condiviso tra app ed estensione, quindi nessun App Group (non disponibile con account gratuito).

**Stack tecnico:** Swift 5, SwiftUI, ActivityKit, WidgetKit, App Intents, XcodeGen, GitHub Actions (runner macOS).

**Spec:** `docs/superpowers/specs/2026-11-30-nightshift-live-activity-design.md`

## Vincoli globali

- iOS minimo 17.0 (le Live Activity ci sono dal 16.1, gli App Intents moderni dal 16; target di prova: iOS 26.6.1).
- Nessuna API privata, nessun App Group, nessuna notifica push, nessun entitlement speciale (account gratuito SideStore).
- Bundle id: `dev.nightshift.app` (app) e `dev.nightshift.app.widgets` (estensione). Due soli App ID: stanno nel limite settimanale del piano gratuito.
- Testi dell'interfaccia e messaggi di commit in italiano. Nessuna attribuzione a Claude nei commit (`CLAUDE.md`). Identità git già impostata nel repo.
- Da Linux non si compila: ogni verifica di build passa da GitHub Actions; ogni verifica di comportamento si fa sul telefono. Non c'è un test automatico eseguibile in locale, e il piano non finge il contrario.
- Una Live Activity dura al massimo 8 ore attiva.

## Review Focus

- "Avvia" lanciata due volte di fila (doppio tocco sul tasto): deve restare una sola attività, nessun errore.
- "Termina" senza attività in corso: deve finire senza errore.
- Live Activity disattivate nelle Impostazioni di iOS (`ActivityAuthorizationInfo().areActivitiesEnabled == false`): l'azione deve dire chiaramente cosa fare, non fallire in silenzio.
- App terminata dall'utente o dal sistema mentre l'attività è attiva: "Termina" lanciata dopo deve trovarla e chiuderla (`Activity<NightShiftAttributes>.activities`, non una variabile in memoria).
- Attività sopravvissuta a un riavvio dell'app (Night Shift ancora accesa): "Avvia" deve riconoscerla e non duplicarla.

---

### Task 1: Scheletro del progetto e build dell'IPA

**Files:**
- Create: `App/project.yml`, `App/Sources/App/NightShiftApp.swift`, `App/Sources/Widgets/NightShiftWidgetBundle.swift`, `.github/workflows/build-ipa.yml`
- Delete: `Spike/` (intera cartella), `.github/workflows/spike-ipa.yml`

**Interfaces:**
- Produces: target `NightShift` (app, bundle `dev.nightshift.app`) e `NightShiftWidgets` (estensione, bundle `dev.nightshift.app.widgets`, incorporata nell'app); cartelle sorgenti `App/Sources/App`, `App/Sources/Shared`, `App/Sources/Widgets`. `Shared` è compilata in entrambi i target.

- [ ] **Step 1: Scrivi `App/project.yml`** con i due target. App: `NSSupportsLiveActivities: YES` e `INFOPLIST_KEY_UILaunchScreen_Generation: YES`, sorgenti `Sources/App` + `Sources/Shared`, dipendenza dall'estensione. Estensione: `type: app-extension`, sorgenti `Sources/Widgets` + `Sources/Shared`, `NSExtensionPointIdentifier: com.apple.widgetkit-extension`. Deployment target 17.0, `SWIFT_VERSION: 5.0`, `GENERATE_INFOPLIST_FILE: YES` (come nello spike).
- [ ] **Step 2: Scrivi `NightShiftApp` (`@main`, una `WindowGroup` con `Text("NightShift")`) e `NightShiftWidgetBundle` (`@main struct NightShiftWidgetBundle: WidgetBundle` con un corpo provvisorio che compila).** Serve solo a far partire la build.
- [ ] **Step 3: Scrivi `.github/workflows/build-ipa.yml`** copiando quello dello spike (`macos-15`, `brew install xcodegen`, `xcodegen generate` in `App`, `xcodebuild ... CODE_SIGNING_ALLOWED=NO`, zip in `Payload/`, upload artefatto `NightShift-ipa`), con scheme `NightShift`. Cancella `Spike/` e il vecchio workflow.
- [ ] **Step 4: Commit e push**, poi controlla il run.

Verifica: il run di Actions è verde e l'artefatto contiene `NightShift.ipa`; `unzip -l` mostra `Payload/NightShift.app/PlugIns/NightShiftWidgets.appex`. In caso di errore, leggi il log del job e correggi.

```bash
git add -A && git commit -m "Sostituisci lo spike con lo scheletro dell'app e dell'estensione widget"
```

### Task 2: Live Activity e controller

**Files:**
- Create: `App/Sources/Shared/NightShiftAttributes.swift`, `App/Sources/App/ActivityController.swift`, `App/Sources/Widgets/NightShiftLiveActivity.swift`
- Modify: `App/Sources/Widgets/NightShiftWidgetBundle.swift`, `App/Sources/App/NightShiftApp.swift` (schermata)

**Interfaces:**
- Produces:
  - `struct NightShiftAttributes: ActivityAttributes` con `struct ContentState: Codable, Hashable { var startedAt: Date }`.
  - `enum ActivityController` con `static func start() async throws -> StartResult` e `static func end() async`.
  - `enum StartResult { case started, alreadyRunning }`.
  - `enum ActivityError: LocalizedError { case disabled }` con messaggio in italiano: "Le Live Activity sono disattivate: attivale in Impostazioni › NightShift."
- Consumes: i target e le cartelle del Task 1.

- [ ] **Step 1: Implementa `ActivityController.start()`**: se `ActivityAuthorizationInfo().areActivitiesEnabled` è falso lancia `ActivityError.disabled`; se `Activity<NightShiftAttributes>.activities` non è vuoto ritorna `.alreadyRunning` senza crearne un'altra; altrimenti `Activity.request(attributes: NightShiftAttributes(), content: .init(state: .init(startedAt: .now), staleDate: nil))` e ritorna `.started`. Non tenere l'attività in una variabile: leggila sempre da `Activity<NightShiftAttributes>.activities`.
- [ ] **Step 2: Implementa `ActivityController.end()`**: per ogni attività in `Activity<NightShiftAttributes>.activities` chiama `end(nil, dismissalPolicy: .immediate)`; nessun errore se la lista è vuota.
- [ ] **Step 3: Implementa `NightShiftLiveActivity: Widget`** con `ActivityConfiguration(for: NightShiftAttributes.self)`: schermata di blocco con icona sole/luna e "Night Shift attiva" + `Text(startedAt, style: .timer)`; Dynamic Island compatta (icona a sinistra, timer a destra), estesa (titolo e timer) e minimale (icona). Aggiungila al `WidgetBundle`.
- [ ] **Step 4: Schermata dell'app**: breve testo in italiano che spiega le due azioni da aggiungere alla shortcut, due pulsanti "Avvia" e "Termina" che chiamano il controller, e un testo con l'esito o l'errore (`ActivityError.disabled` incluso).
- [ ] **Step 5: Commit e push**, attendi la build verde.

Verifica sul telefono (installa l'IPA con SideStore): "Avvia" mostra la Live Activity nella Dynamic Island e nella schermata di blocco, con il timer che avanza senza riaprire l'app; "Avvia" due volte di fila non ne crea una seconda e scrive "già attiva"; "Termina" la fa sparire; "Termina" senza attività non dà errore; dopo aver chiuso l'app dal selettore, "Termina" la chiude comunque.

```bash
git add -A && git commit -m "Aggiungi la Live Activity e il controller per avviarla e chiuderla"
```

### Task 3: Azioni di Comandi e documentazione

**Files:**
- Create: `App/Sources/App/Intents.swift`
- Modify: `CLAUDE.md` (sezione "Comandi"), `App/Sources/App/NightShiftApp.swift` (testo della schermata, se serve)

**Interfaces:**
- Consumes: `ActivityController.start()` / `end()` e `ActivityError` dal Task 2.
- Produces: `struct AvviaLiveActivityIntent: AppIntent` (titolo "Avvia Live Activity", `static var openAppWhenRun = true`), `struct TerminaLiveActivityIntent: AppIntent` (titolo "Termina Live Activity", senza `openAppWhenRun`), `struct NightShiftShortcuts: AppShortcutsProvider` che li elenca con frasi in italiano.

- [ ] **Step 1: Implementa i due intent** con `perform() async throws -> some IntentResult`: chiamano il controller e propagano `ActivityError.disabled` come errore leggibile; l'esito `.alreadyRunning` non è un errore.
- [ ] **Step 2: Implementa `NightShiftShortcuts`** così le azioni compaiono in Comandi senza configurare nulla.
- [ ] **Step 3: Aggiorna `CLAUDE.md`, sezione "Comandi"**: come si genera il progetto (`cd App && xcodegen generate`), come si ottiene l'IPA (workflow `Build IPA`, artefatto `NightShift-ipa`, installazione con SideStore), e come si modifica la shortcut (azione "Avvia Live Activity" nel ramo che accende, "Termina Live Activity" in quello che spegne).
- [ ] **Step 4: Commit e push**, attendi la build verde.

Verifica sul telefono: in Comandi, cercando "NightShift", compaiono le due azioni; nella shortcut "SNS" aggiunte nei due rami, il tasto del Centro di Controllo accende la Night Shift e avvia la Live Activity, e il secondo tocco spegne la Night Shift e la chiude. Annota se l'app si apre per un istante all'avvio e se la Live Activity compare comunque a telefono bloccato.

```bash
git add -A && git commit -m "Esponi avvio e chiusura della Live Activity come azioni di Comandi"
```
