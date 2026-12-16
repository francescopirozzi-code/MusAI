# MusAI — Guida Museale Interattiva con Intelligenza Artificiale

**MusAI** è un'applicazione mobile sviluppata in **Flutter** che arricchisce l'esperienza di visita nei musei grazie a un assistente AI contestuale e multilingua, offrendo al contempo ai curatori museali una dashboard dedicata per gestire il catalogo delle opere e analizzare i dubbi ricorrenti dei visitatori.

---

## Funzionalità Principali

### Lato Visitatore
* **Scoperta dei musei:** Ricerca testuale oppure rilevamento automatico del museo più vicino tramite geolocalizzazione GPS (`geolocator`).
* **Esplorazione del catalogo:** Navigazione delle opere esposte tramite lista scorrevole, ricerca per titolo/artista o ricerca rapida tramite codice cartellino.
* **Scheda opera e Chat AI contestuale:** Consultazione di immagini, autore, periodo e descrizione dettagliata affiancata a una chat interattiva ancorata esclusivamente ai dati verificati dal curatore.
* **Supporto multilingua automatico:** L'assistente AI risponde automaticamente nella lingua utilizzata dal visitatore.

### Lato Curatore
* **Accesso riservato:** Schermata di login dedicata ai curatori pre-autorizzati per gestire esclusivamente il catalogo del proprio museo.
* **Gestione completa delle opere (CRUD):** Creazione, modifica ed eliminazione delle schede opera con supporto al caricamento di immagini da dispositivo (`image_picker`) o tramite URL.
* **Generazione e sintesi con AI:** Trasformazione rapida di appunti grezzi in un riassunto breve e in una scheda completa strutturata.
* **Analisi dei dubbi dei visitatori:** Raccolta delle domande poste davanti a ciascuna opera e sintesi automatica tramite AI dei temi più ricorrenti.

---

## Struttura dell'Archivio

La repository segue l'organizzazione standard di un progetto Flutter:

```text
musai/
├── android/                       # File nativi e configurazione Gradle per Android
├── ios/                           # File nativi per la build iOS
├── web/                           # Risorse per l'esecuzione su browser Web
├── test/                          # Test automatici del progetto Flutter
├── lib/                           # Codice sorgente principale dell'applicazione (Dart / Flutter)
│   ├── main.dart                  # Entry point, tema Material e inizializzazione Supabase
│   ├── groq_service.dart          # Servizio API Groq (chat visitatori, bozze schede, analisi dubbi)
│   ├── museum_list_screen.dart    # Home: elenco musei, ricerca, GPS e accesso area curatori
│   ├── museum_detail_screen.dart  # Dettaglio museo e catalogo opere filtrabile
│   ├── artwork_detail_screen.dart # Scheda opera e chat AI contestuale multilingua
│   ├── curator_auth_screen.dart   # Schermata di login riservata ai curatori
│   └── curator_dashboard.dart     # Dashboard curatore: CRUD opere, editor AI e analisi domande
├── pubspec.yaml                   # Metadati e dipendenze del progetto Flutter
├── analysis_options.yaml          # Regole di analisi statica del codice Dart
└── README.md                      # Documentazione del progetto
```

---

## Stack Tecnologico
Per il frontend abbiamo usato flutter e Dart, per il backend Supabase, e per l'intelligenza artificiale chiamate API a Groq.