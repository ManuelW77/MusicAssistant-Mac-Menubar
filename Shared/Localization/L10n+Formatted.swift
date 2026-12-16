import Foundation

/// Format-Strings mit Interpolation. Vorlagen enthalten `{0}` als Platzhalter;
/// fehlt eine Sprache, gilt die englische Vorlage.
public extension L10n {
    private static func format(_ templates: [Language: String], _ argument: String, _ language: Language) -> String {
        let template = templates[language] ?? templates[.en] ?? "{0}"
        return template.replacingOccurrences(of: "{0}", with: argument)
    }

    static func reconnecting(attempt: Int, _ language: Language) -> String {
        format([
            .cs: "Další pokus ({0})…",
            .da: "Nyt forsøg ({0})…",
            .de: "Erneuter Versuch ({0})…",
            .en: "Retry attempt {0}…",
            .es: "Reintentando ({0})…",
            .fi: "Uusi yritys ({0})…",
            .fr: "Nouvelle tentative ({0})…",
            .hr: "Ponovni pokušaj ({0})…",
            .it: "Nuovo tentativo ({0})…",
            .nb: "Nytt forsøk ({0})…",
            .nl: "Opnieuw proberen ({0})…",
            .pl: "Ponowna próba ({0})…",
            .pt: "Nova tentativa ({0})…",
            .sk: "Ďalší pokus ({0})…",
            .sl: "Ponovni poskus ({0})…",
            .sv: "Nytt försök ({0})…",
        ], String(attempt), language)
    }

    static func connectionFailed(_ detail: String, _ language: Language) -> String {
        format([
            .cs: "Připojení se nezdařilo: {0}",
            .da: "Forbindelsen mislykkedes: {0}",
            .de: "Verbindung fehlgeschlagen: {0}",
            .en: "Connection failed: {0}",
            .es: "Error de conexión: {0}",
            .fi: "Yhteys epäonnistui: {0}",
            .fr: "Échec de la connexion : {0}",
            .hr: "Povezivanje nije uspjelo: {0}",
            .it: "Connessione non riuscita: {0}",
            .nb: "Tilkoblingen mislyktes: {0}",
            .nl: "Verbinding mislukt: {0}",
            .pl: "Połączenie nie powiodło się: {0}",
            .pt: "Falha na conexão: {0}",
            .sk: "Pripojenie zlyhalo: {0}",
            .sl: "Povezava ni uspela: {0}",
            .sv: "Anslutningen misslyckades: {0}",
        ], detail, language)
    }

    static func playerListLoadFailed(_ detail: String, _ language: Language) -> String {
        format([
            .cs: "Seznam přehrávačů se nepodařilo načíst: {0}",
            .da: "Afspillerlisten kunne ikke indlæses: {0}",
            .de: "Player-Liste konnte nicht geladen werden: {0}",
            .en: "Failed to load player list: {0}",
            .es: "No se pudo cargar la lista de reproductores: {0}",
            .fi: "Soitinluettelon lataus epäonnistui: {0}",
            .fr: "Impossible de charger la liste des lecteurs : {0}",
            .hr: "Popis playera nije moguće učitati: {0}",
            .it: "Impossibile caricare l’elenco dei player: {0}",
            .nb: "Kunne ikke laste inn avspillerlisten: {0}",
            .nl: "Spelerslijst kon niet worden geladen: {0}",
            .pl: "Nie udało się wczytać listy odtwarzaczy: {0}",
            .pt: "Falha ao carregar a lista de reprodutores: {0}",
            .sk: "Zoznam prehrávačov sa nepodarilo načítať: {0}",
            .sl: "Seznama predvajalnikov ni bilo mogoče naložiti: {0}",
            .sv: "Det gick inte att läsa in spelarlistan: {0}",
        ], detail, language)
    }

    static func versionAvailable(_ version: String, _ language: Language) -> String {
        format([
            .cs: "Je dostupná verze {0}",
            .da: "Version {0} er tilgængelig",
            .de: "Version {0} verfügbar",
            .en: "Version {0} available",
            .es: "Versión {0} disponible",
            .fi: "Versio {0} saatavilla",
            .fr: "Version {0} disponible",
            .hr: "Dostupna je verzija {0}",
            .it: "Versione {0} disponibile",
            .nb: "Versjon {0} tilgjengelig",
            .nl: "Versie {0} beschikbaar",
            .pl: "Dostępna wersja {0}",
            .pt: "Versão {0} disponível",
            .sk: "Je dostupná verzia {0}",
            .sl: "Na voljo je različica {0}",
            .sv: "Version {0} tillgänglig",
        ], version, language)
    }

    /// Pluralformen: Slawische Sprachen (cs/sk/pl/sl/hr) haben mehrere Formen;
    /// Rest unterscheidet nur 1 / andere Zahlen.
    static func connectedPlayersFound(_ count: Int, _ language: Language) -> String {
        let n = count
        let mod10 = n % 10
        let mod100 = n % 100
        let n1 = mod10 == 1 && mod100 != 11
        let few = (2...4).contains(mod10) && !(12...14).contains(mod100)
        let text: String
        switch language {
        case .de: text = n == 1 ? "Verbunden – 1 Player gefunden" : "Verbunden – \(n) Player gefunden"
        case .en: text = n == 1 ? "Connected – 1 player found" : "Connected – \(n) players found"
        case .da: text = n == 1 ? "Forbundet – 1 afspiller fundet" : "Forbundet – \(n) afspillere fundet"
        case .es: text = n == 1 ? "Conectado: 1 reproductor encontrado" : "Conectado: \(n) reproductores encontrados"
        case .fi: text = n == 1 ? "Yhdistetty – löytyi 1 soitin" : "Yhdistetty – löytyi \(n) soitinta"
        case .fr: text = n <= 1 ? "Connecté – \(n) lecteur trouvé" : "Connecté – \(n) lecteurs trouvés"
        case .it: text = n == 1 ? "Connesso – 1 player trovato" : "Connesso – \(n) player trovati"
        case .nb: text = n == 1 ? "Tilkoblet – 1 avspiller funnet" : "Tilkoblet – \(n) avspillere funnet"
        case .nl: text = n == 1 ? "Verbonden – 1 speler gevonden" : "Verbonden – \(n) spelers gevonden"
        case .pt: text = n == 1 ? "Conectado – 1 reprodutor encontrado" : "Conectado – \(n) reprodutores encontrados"
        case .sv: text = n == 1 ? "Ansluten – 1 spelare hittad" : "Ansluten – \(n) spelare hittades"
        case .cs:
            if n == 1 { text = "Připojeno – nalezen 1 přehrávač" }
            else if (2...4).contains(n) { text = "Připojeno – nalezeny \(n) přehrávače" }
            else { text = "Připojeno – nalezeno \(n) přehrávačů" }
        case .sk:
            if n == 1 { text = "Pripojené – nájdený 1 prehrávač" }
            else if (2...4).contains(n) { text = "Pripojené – nájdené \(n) prehrávače" }
            else { text = "Pripojené – nájdených \(n) prehrávačov" }
        case .pl:
            if n == 1 { text = "Połączono – znaleziono 1 odtwarzacz" }
            else if few { text = "Połączono – znaleziono \(n) odtwarzacze" }
            else { text = "Połączono – znaleziono \(n) odtwarzaczy" }
        case .sl:
            if mod100 == 1 { text = "Povezano – najden \(n) predvajalnik" }
            else if mod100 == 2 { text = "Povezano – najdena \(n) predvajalnika" }
            else if mod100 == 3 || mod100 == 4 { text = "Povezano – najdeni \(n) predvajalniki" }
            else { text = "Povezano – najdenih \(n) predvajalnikov" }
        case .hr:
            if n1 { text = "Povezano – pronađen \(n) player" }
            else if few { text = "Povezano – pronađena \(n) playera" }
            else { text = "Povezano – pronađeno \(n) playera" }
        }
        return text
    }

    static func addedToPlaylist(_ name: String, _ language: Language) -> String {
        format([
            .cs: "Přidáno do „{0}“",
            .da: "Føjet til »{0}«",
            .de: "Zu „{0}“ hinzugefügt",
            .en: "Added to \"{0}\"",
            .es: "Añadido a «{0}»",
            .fi: "Lisätty soittolistaan ”{0}”",
            .fr: "Ajouté à « {0} »",
            .hr: "Dodano u „{0}“",
            .it: "Aggiunto a «{0}»",
            .nb: "Lagt til i «{0}»",
            .nl: "Toegevoegd aan “{0}”",
            .pl: "Dodano do „{0}”",
            .pt: "Adicionado a “{0}”",
            .sk: "Pridané do „{0}“",
            .sl: "Dodano v „{0}“",
            .sv: "Tillagd i ”{0}”",
        ], name, language)
    }

    static func genericError(_ detail: String, _ language: Language) -> String {
        format([
            .cs: "Chyba: {0}",
            .da: "Fejl: {0}",
            .de: "Fehler: {0}",
            .en: "Error: {0}",
            .es: "Error: {0}",
            .fi: "Virhe: {0}",
            .fr: "Erreur : {0}",
            .hr: "Pogreška: {0}",
            .it: "Errore: {0}",
            .nb: "Feil: {0}",
            .nl: "Fout: {0}",
            .pl: "Błąd: {0}",
            .pt: "Erro: {0}",
            .sk: "Chyba: {0}",
            .sl: "Napaka: {0}",
            .sv: "Fel: {0}",
        ], detail, language)
    }

    static func updateAvailableBody(_ version: String, _ language: Language) -> String {
        format([
            .cs: "Je dostupná verze {0}. Kliknutím otevřete Nastavení.",
            .da: "Version {0} er tilgængelig. Klik for at åbne Indstillinger.",
            .de: "Version {0} ist verfügbar. Klicken, um die Einstellungen zu öffnen.",
            .en: "Version {0} is available. Click to open Settings.",
            .es: "La versión {0} está disponible. Haz clic para abrir Ajustes.",
            .fi: "Versio {0} on saatavilla. Avaa Asetukset napsauttamalla.",
            .fr: "La version {0} est disponible. Cliquez pour ouvrir les Réglages.",
            .hr: "Dostupna je verzija {0}. Klikni za otvaranje Postavki.",
            .it: "La versione {0} è disponibile. Fai clic per aprire Impostazioni.",
            .nb: "Versjon {0} er tilgjengelig. Klikk for å åpne Innstillinger.",
            .nl: "Versie {0} is beschikbaar. Klik om Instellingen te openen.",
            .pl: "Dostępna jest wersja {0}. Kliknij, aby otworzyć Ustawienia.",
            .pt: "A versão {0} está disponível. Clique para abrir os Ajustes.",
            .sk: "Je dostupná verzia {0}. Kliknutím otvoríte Nastavenia.",
            .sl: "Na voljo je različica {0}. Klikni za odpiranje Nastavitev.",
            .sv: "Version {0} är tillgänglig. Klicka för att öppna Inställningar.",
        ], version, language)
    }
}
