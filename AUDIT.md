# Code-Audit mitori-app, 23.12.2026, Stand 06cde66

## Urteil

Das Repo ist gut wartbar und seit dem letzten Audit vom selben Tag etwas besser geworden: Alle sieben Funde sind behoben, und die Bestandsliste ist von 44 auf 41 Einträge gesunken. Was bleibt, sind einzelne Regeln, die an zwei bis vier Stellen stehen, obwohl es anderswo schon die bessere Form gibt. Ein Fund trifft Nutzer: Wer das Fenster während einer Prüfungsrunde schließt, verliert die Einschätzungen ohne Nachfrage (Fund 1). Das Audit hat den Code gelesen und die Strukturprüfung laufen lassen, nicht die Tests.

## Kennzahlen

| | letztes Audit | jetzt |
|---|---|---|
| Quelldateien | 448 | 456 |
| Einträge in der Bestandsliste | 44 | 41 |
| größte Datei (Zeilen) | 9563 (Oberflächentest); ohne Tests 950 (Raster-Diagramm im Stil Shinki) | unverändert |
| längste Funktion (Zeilen) | 253 (ein Testfall); ohne Tests 91 (Einlesen der Lernpakete) | 253 (derselbe Testfall); ohne Tests 64 (Einlesen der Kalenderdatei) |

## Funde

### 1. Die Prüfungsrunde baut die Frage „Verwerfen?“ selbst, und beim Schließen des Fensters fehlt sie.

Behoben: #229, #230

Für „vor dem Verlassen fragen“ gibt es einen gemeinsamen Baustein. Die Prüfungsrunde und ihre Bewertungsseite haben stattdessen je einen eigenen Dialog. Das Fenster fragt beim Schließen nur Seiten mit dem gemeinsamen Baustein, es schließt also ohne Frage, auch wenn schon Techniken eingeschätzt sind. Wer das Verhalten beim Verlassen ändert, muss drei Stellen kennen.

Vorschlag: Beide Seiten benutzen den Baustein. Die Frage beim Schließen ist neues Verhalten und bekommt mit ihrem Testfall einen eigenen PR. Aufwand klein. Risiko gering; Tests für Zurück und Verwerfen gibt es, für das Schließen während einer Runde nicht.

Beleg: `app/qml/ExamRoundPage.qml:39-80`, `app/qml/ExamEndPage.qml:31-42`, `app/qml/ExamEndPage.qml:73-97`, `app/qml/LeaveDialog.qml:110-134`, `app/qml/CourseNewPage.qml:32-42`, `app/qml/Main.qml:86-105`

### 2. Das Ersetzen aller Daten umgeht die Stelle, die beide Datenbanken zusammenhält.

Behoben: #227

Übungsbuch und Kursbuch sollen immer gemeinsam über einen Baustein kopiert und zusammengeführt werden. Beim Ersetzen durch eine Sicherung zählt der Sicherungsdienst die beiden Datenbanken und ihre Tabellen selbst auf. Käme eine dritte dazu und würde hier vergessen, bliebe beim Ersetzen ein Teil der alten Daten stehen.

Vorschlag: Der Baustein kann neben „kopieren“ und „zusammenführen“ auch „ersetzen“. Aufwand klein. Risiko gering, Tests vorhanden.

Beleg: `app/services/backup.cpp:294-295`, `app/store/userdata.h:10-17`

### 3. Dieselben Zahlen werden an zwei Stellen berechnet oder verschieden geschrieben.

Behoben: #232

Die Aufteilung der fälligen Techniken in „unsicher“ und „neu“ und die Übungstage der letzten 30 Tage rechnen das Startmenü und die Seite dahinter je selbst aus. Wer eine der Regeln ändert, bekommt sonst im Menü eine andere Zahl als auf der Seite. Der Durchschnitt einer Prüfungsrunde wird einmal berechnet, aber verschieden geschrieben: Ein glatter Wert heißt in der Statistik „3“, im Prüfungsmodus „3,0“.

Vorschlag: Die Zählregeln stehen einmal in einem Dienst, den Menü und Seiten fragen; der Durchschnitt bekommt eine gemeinsame Schreibweise. Welche gilt, ist eine kleine sichtbare Änderung und zu entscheiden. Aufwand klein bis mittel. Risiko gering; für die Aufteilung auf „Heute üben“ fehlt ein Test.

Beleg: `app/qml/TodayPage.qml:36-38`, `app/services/startboard.cpp:188-197`, `app/qml/StatsPage.qml:30-36`, `app/services/startboard.cpp:221-233`, `app/qml/StatsPage.qml:44-47`, `app/qml/ExamPage.qml:41-43`

### 4. Welche Felder eine Notiz hat, steht in mehreren Datenbankabfragen einzeln.

Behoben: #228

Bekommt eine Notiz oder ein Hefteintrag ein neues Feld, müssen bei Notizen vier Abfragen gleich geändert werden, bei Einträgen drei und eine gemeinsame Liste, die nur eine Abfrage benutzt.

Vorschlag: Je eine Liste für Einträge und Notizen, die alle Leseabfragen verwenden, wie bei Lehrgängen und Graden. Aufwand klein. Risiko gering, Tests vorhanden.

Beleg: `app/store/coursebook.cpp:19,506,538,552,572`, `app/store/practicelog.cpp:313,327,345,354`

### 5. Speichern und Fehlermeldung sind im Übungsteil dreimal gebaut.

Behoben: #236

Einschätzung, Notiz und Prüfungsrunde setzen, melden und löschen ihren Fehler jeweils selbst. Auch das Übernehmen einer neuen Einschätzung und das Einlesen der Übersicht stehen je zweimal da. Eine Abweichung gibt es schon: Der Zähler für Notizänderungen steigt beim Neuladen nach Abgleich oder Sicherung nicht, obwohl die Beschreibung es zusagt. Die Seiten merken das nicht, weil sie das Signal trotzdem bekommen.

Vorschlag: Je eine Funktion für „gespeichert oder Fehler“, „Einschätzung übernehmen“ und „Übersicht lesen“, nach dem Vorbild des Kursbuchs. Aufwand klein. Risiko gering, Tests vorhanden.

Beleg: `app/services/practice.cpp:98,110,432,440,519,534`, `app/services/practice.cpp:103-109,525-533`, `app/services/practice.cpp:51-54,57-74`, `app/services/practice.h:25`, `app/services/coursedata.cpp:23-34`

### 6. Einige Teile benutzt die App nicht mehr.

Behoben: #235, ohne die Einstellungen der Diagramme (bleiben)

Vier Funktionen ruft nur noch ein Test auf, eine davon hat ein eigenes Zeitbudget im Leistungstest. Zwei Bausteine der Oberfläche ruft nichts auf. Dazu kommen 22 Einstellungen der aus Kante übernommenen Diagramme im Stil Shinki, die niemand setzt.

Vorschlag: Funktionen und Bausteine entfernen und die Tests auf die Wege der App umstellen. Die Einstellungen der Diagramme nur, wenn der Eigentümer zustimmt: Beide Stile sollen dieselbe Schnittstelle haben, und ob die Kopien so bleiben, ist noch offen. Aufwand klein, Diagramme mittel. Risiko gering.

Beleg: `app/store/practicelog.cpp:172,177`, `app/services/practice.cpp:352`, `app/services/bundles.cpp:288`, `app/qml/Look/LookTextArea.qml`, `shinki/qml/Shinki/ShinkiPageTitle.qml`, `shinki/qml/Shinki/ShinkiBarChart.qml:48-84`, `shinki/qml/Shinki/ShinkiHeatGrid.qml:97-113`, `shinki/README.md:266`

### 7. Seiten kennen die Sonderfälle einzelner Sparten beim Namen.

Behoben: #234

Dass bei Shinki Toho nur die Technik gefragt wird, entscheidet die Seite der Prüfungsrunde, die übrigen Prüfungsregeln dieser Sparte stehen im Dienst. Auch woran man ein Lernpaket erkennt, steht in zwei Dateien der Oberfläche und im Katalog. Nach `ARCHITECTURE.md` enthält eine Seite keine Regel. Eine weitere Sparte mit eigener Prüfungsform müsste man auch in der Seite suchen.

Vorschlag: Der Prüfungsdienst sagt, ob nur die Technik gezeigt wird; der Dienst für Lernpakete sagt, ob ein Eintrag aus einem Paket stammt. Aufwand klein. Risiko gering, Tests vorhanden.

Beleg: `app/qml/ExamRoundPage.qml:137`, `app/services/exam.cpp:15,139-157`, `app/qml/TechniqueBody.qml:38-39`, `app/qml/playlists.js:6,15`, `app/catalog/lessons.h:30-31`

### 8. Vier Dienste prüfen jeder für sich, ob sich die Sprache wirklich geändert hat.

Behoben: #231

Ein Sprachwechsel löst mehrere Meldungen aus. Programm, Lehrgänge, Glossar und Videopakete verwerfen Wiederholungen mit demselben Block. Ein neuer Dienst mit übersetzten Daten muss ihn abschreiben.

Vorschlag: Die zentrale Meldestelle bekommt ein zweites Signal, das genau einmal je Wechsel kommt. Das vorhandene bleibt, weil die Namen der Stufen auch die spätere Meldung brauchen. Aufwand klein. Risiko gering bis mittel wegen dieser Reihenfolge, Tests vorhanden.

Beleg: `app/services/programme.cpp:63-67`, `app/services/courses.cpp:79-83`, `app/services/glossary.cpp:40-44`, `app/services/bundles.cpp:81-85`, `app/catalog/catalog.cpp:72-76`, `app/services/practice.cpp:37`

### 9. Jede neue Testdatei der Oberfläche kopiert das Grundgerüst.

Behoben: #238

Das Fenster starten, eine Seite öffnen und warten, bis sie steht, ist in jeder Datei neu geschrieben, und die Kopien weichen ab. Muss das Warten nach einem Update angepasst werden, wird eine vergessene Datei unzuverlässig.

Vorschlag: Ein gemeinsamer Testbaustein; der große Oberflächentest zieht erst mit, wenn dort ohnehin gearbeitet wird. Aufwand klein bis mittel. Risiko gering, es betrifft nur Tests.

Beleg: `app/tests/qml/tst_ui.qml:47-72,136`, `app/tests/qml/tst_keyboard.qml:15-43`, `app/tests/qml/tst_notes.qml:17-58`, `app/tests/qml/tst_sheethost.qml:17-45`, `app/tests/qml-look/tst_gone.qml:25-54`, `app/tests/qml-look/tst_look.qml:32-105`, `app/tests/perf/tst_perf.qml:76-156`

### 10. Eine angefangene Notiz im Videospieler wird an zwei Stellen gehalten und von Hand abgeglichen.

Behoben: #233

Text und Technik liegen im Eingabefeld und noch einmal im Spieler, damit eine Drehung des Telefons sie nicht löscht. Eine dritte Datei gleicht beide ab. Wann gespeichert wird, entscheiden alle drei. Ein Fehler kostet hier Text des Nutzers.

Vorschlag: Der Entwurf liegt nur im Spieler, mit einer Regel zum Speichern; das Feld zeigt ihn an und meldet Änderungen. Aufwand mittel. Risiko mittel, weil es um Text des Nutzers geht; gute Tests sind da.

Beleg: `app/qml/PlayerView.qml:132-149,173-177,194`, `app/qml/PlayerUpright.qml:135-143,157-188`, `app/qml/NoteRow.qml:18-55`

## Sicherheit

Entfällt, weil Mitori nur selbst Verbindungen aufbaut und keine von anderen Geräten annimmt.

## Seit dem letzten Audit

Alle sieben Funde vom 23.12.2026 (Stand f08422e) sind am Code nachgeprüft und behoben:

1. Ob ein Video auf dem Gerät liegt, steht an einer Stelle (#208).
2. Das Verschieben fragt das Laden, ob gerade etwas lädt (#210).
3. Was auf das Einspielen einer Sicherung folgt, ist an einer Stelle verbunden (#211).
4. Eingabezeile und Ersatz für unbekannte Techniken sind gemeinsam (#207, #213).
5. Jede Trefferart der Suche ist eine Beschreibung (#224).
6. Die eigenen Grade bekommen ihre Daten ohne Sonderrecht (#209).
7. Die zwei langen Funktionen sind geteilt (#206).

Weiter offen, ohne eigenen Fund:

- Ob die drei Diagramme im Stil Shinki Kopien bleiben (siehe Fund 6).
- Sechs Dienste schreiben, verschieben oder löschen Dateien selbst, und einige Feldnamen des Katalogs werden außerhalb gelesen. Beides steht als bekannte Abweichung in `ARCHITECTURE.md`.
- Die Datei für die Suche hat vier Aufgaben: Schreibweisen, Techniknamen in Notizen, Suchindex und Textausschnitt (`app/services/searchkey.h:25,97,266,413`). Aufteilen, wenn dort ohnehin gearbeitet wird.

Vom Eigentümer abgelehnt: keiner, soweit das Repo es zeigt.
