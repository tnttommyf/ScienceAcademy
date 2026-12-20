# ScienceAcademy
Private scientific learning app for iOS.

## Entwicklungsstand 0.1

Native SwiftUI-App für iPhone ab iOS 17 im Hochformat. Das Projekt entsteht mit XcodeGen aus `project.yml`. Die erste Phase ist eine Entwicklungsversion. Die iOS-Funktionen brauchen noch einen Build und Tests auf Apple-Plattformen.

### Ohne Mac zum Build

Im privaten GitHub-Repository unter **Actions → iOS → Run workflow** den Branch main auswählen. Der manuelle Start vermeidet unerwarteten Verbrauch kostenpflichtiger macOS-Minuten. Vorher Freikontingent und Ausgabenlimit prüfen. Der Workflow führt die Swift-Tests aus, installiert XcodeGen, kompiliert das Release für physische Geräte und stellt nach Erfolg das Artefakt ScienceAcademy-iOS bereit. Das Artefakt enthält zwei unsignierte IPA-Dateien.

Für Windows und einen ersten privaten Test die Variante **ScienceAcademy-app-only.ipa** aus dem Artefakt entpacken. Mit [AltStore Classic](https://faq.altstore.io/altstore-classic/how-to-install-altstore-windows) und AltServer auf dem eigenen PC signieren und installieren. Die Datei auf das iPhone übertragen und in AltStore über My Apps und das Plus auswählen. Je nach iOS-Version Entwicklermodus einschalten und dem eigenen Entwicklerprofil vertrauen. Apple-Zugangsdaten ausschließlich im selbst gewählten Signierwerkzeug verwenden. Bei kostenlosen persönlichen Profilen ist meist nach sieben Tagen eine erneute Signierung erforderlich. Vor Änderungen an Bundle-ID oder Installation ein Backup exportieren.

Die Fassung **ScienceAcademy-unsigned.ipa** enthält zusätzlich die Widget-Erweiterung. Für gemeinsame Daten müssen App und Erweiterung mit passenden Provisioning-Profilen und derselben registrierten App Group signiert werden. Die IDs in project.yml und Core/Style.swift sind vor eigener Provisionierung abzugleichen. Einfache Sideloading-Werkzeuge können die Erweiterung oder Berechtigungen entfernen. Die Anzeige hängt vom Aktualisierungsbudget von iOS ab. Eine unsignierte IPA lässt sich nicht unmittelbar auf dem iPhone öffnen.

### Funktionsumfang im Quellcode

- Fünf Tabs, neun verschiebbare Banner mit Soft-Haptik beim Ablegen, lokale Fotos, globale Bannerhelligkeit, zwölf vorgegebene Paletten, Schriftgröße, Widget-Farbvorschau und alphabetische Funktionsmenüs. Deutsche und englische Navigation. Die Texte der Lektionen sind deutsch.
- Fünf getrennte Lernpfade, offene Volltextbibliothek, Lesezeichen, Vorlesen und Stoppen, Karten und Fehlertraining. Ein Level enthält derzeit eine Auswahlfrage mit zwei Antworten und Begründung. Drei Fehlversuche erzwingen im Pfad einen Neustart. Wiederholung mischt die Reihenfolge. Der erste Abschluss gibt 25 XP. Fortsetzen öffnet das letzte Level neu.
- Aktive Zeit in der Lektionsansicht bis 15 Sekunden nach Öffnen oder Berührung. Längeres stilles Lesen kann unterzählt werden. 300 Sekunden ergeben einen Streak-Tag. Die Anzeige berücksichtigt den gestrigen Tag bis zum Ende des laufenden Tages. Statistiken, Einstellungen, Fotos und Fortschritt liegen lokal. JSON-Export und bestätigter Import in den Optionen. Sicherungen enthalten private Bilder im Klartext.
- SceneKit-Modell mit Kamerasteuerung, Rotation und Pause sowie gekoppeltes Diagramm zum Abstandsgesetz. Offline-Periodensystem mit Suche, Gruppenfilter und Mehrfachauswahl. Elementdaten aus [PubChem, National Library of Medicine](https://pubchem.ncbi.nlm.nih.gov/rest/pug/periodictable/JSON). Englische Gruppenbezeichnungen und einzelne Datenfelder bleiben erhalten. Unbekannte Werte werden ausgelassen.
- NASA-RSS beim Öffnen und Herunterziehen, Dublettenprüfung nach URL, Teilen, Vorlesen und Originalquelle. Science Live enthält externe Links. Science Tracker zeigt drei statische öffentliche Forschungsorte in MapKit. Die KI-Seite zeigt den fehlenden Anschluss und bietet lokale Suche.
- WidgetKit für drei Homescreen-Größen und zwei Sperrbildschirmformate. Keine Schlüssel und keine externen KI-Aufrufe.

### Inhalte und Erweiterung

Core/Catalog.swift enthält 14 Lektionen. Sechs behandeln Licht, Kreisbahnen, Spektroskopie, Zeitdilatation, Rotationskurven und den Bullet Cluster. Je zwei behandeln Fundkontext und Radiokohlenstoff, Fährten und Erhaltung, Beweismittel und Bayes sowie Erinnerung und kausale Vergleiche. Die fünf Stufen sind bisher nur in Astrophysik vertreten. Quellen stehen an jedem Eintrag, teilweise als Übersichtsseiten. Eine redaktionelle Fachprüfung ist offen.

Das Format pro Zeile ist `stabile ID|Fachindex|Stufe|Titel|Text|Frage|Lösung|Distraktor|Erklärung|HTTPS-Quelle`. IDs bleiben nach Veröffentlichung unverändert. Die Reihenfolge innerhalb eines Faches steuert die Freischaltung. Das Format unterstützt noch keine hierarchischen Unterkapitel. Core/Academy.swift enthält die Regeln. App enthält die Ansichten. Widget und App teilen sich Core/Style.swift. Media/atlas.png enthält neun KI-generierte Illustrationen einschließlich hypothetischer Rekonstruktionen. Sie sind keine wissenschaftlichen Befundbilder.

### Prüfung

`bash Tests/run.sh` mit Swift 6 prüft Lernregeln, Streak-Grenzen, Inaktivität, Sortierung, Designwerte, Datenwiederherstellung, RSS und Elementraster. Die Tests kompilieren den plattformunabhängigen Kern und parsen die SwiftUI- und Widget-Dateien. Optional führt `NASA_XML=/pfad/feed.xml bash Tests/run.sh` den Parser mit einem gespeicherten Feed aus.

Noch offen sind iOS-Typprüfung und Gerätetests für kleines und großes Display, Safe Areas, Bannerbewegung, alle Farbpaletten, Hintergrundwechsel, App-Neustart, Sicherung aus Dateien, Widget-Datenaustausch, Offline-Fehler, Sprachausgabe und 3D-Gesten. Die Tests des JSON-Roundtrips ersetzen keinen Neustarttest.

### Weitere Phasen des Gesamtauftrags

1. iOS-Build und Gerätetests absichern. Persistenzmigrationen, komplette Lokalisierung, Lernzeit in weiteren Modulen, Lernzielerinnerungen, Wiederholungsplanung und differenzierte Aufgaben ergänzen.
2. Quellengeprüfte Fachinhalte und fünf Stufen in allen Fächern ausbauen. Dazu gehören die restlichen Themen, Lexikon, Personen, offene Fragen, Gedankenexperimente, Formelsammlung, Experimente, Elementdetails und Audio mit Sperrbildschirmsteuerung.
3. Planetarium, sensorbasierter Himmel, lizenzierte 3D-Sammlungen und erweiterte Steuerung entwickeln. Weitere 27 Bannermotive, täglicher Wechsel, individuelle Helligkeit und vollständiger Widgeteditor fehlen.
4. Weitere Nachrichtenquellen, Übersetzung, Cache, Raumfahrtkalender, Benachrichtigungen, Hintergrundaktualisierung, Live-Medien, Radare und Projektinformationen ergänzen. Rechte und Verfügbarkeit je Anbieter prüfen.
5. Multimodaler KI-Professor mit Quellenkontrolle, Chat, Medien, Sprache und Dokumenten. Vorschlag ist die OpenAI Responses API hinter einem authentifizierten Server mit serverseitigem Secret Store, kurzlebigen Sitzungen, Upload-Prüfung, Löschfristen und Ausgabenlimit. Text, Bilder, Werkzeuge und Hosting können nutzungsabhängige Kosten verursachen. Bisher sind weder Anbieter noch Budget beauftragt. Kein API-Schlüssel gehört in die App, ins Repository oder in den Chat.
