# Code-Audit mitori-app, 24.12.2026, Stand 532725c

## Urteil

Das Repo ist gut wartbar und seit dem letzten Audit etwas besser geworden: Alle zehn Funde von damals sind am Code behoben, einer bis auf einen bewusst offenen Rest (die ungenutzten Einstellungen der Diagramme), und die Bestandsliste ist nicht gewachsen. Die neuen Funde sind weniger und kleiner als beim letzten Mal; keiner spricht vom Aufbau her gegen das Release. Fund 2 trifft Nutzer, aber nur, wenn eine Seite über Mitternacht offen bleibt.

Das Audit hat den Code gelesen, nicht gebaut und keine Tests laufen lassen. Vollständig gelesen sind die meisten Dienste und Seiten. Nur überflogen oder nicht gelesen sind Teile der Speicherschicht, das Abspielen von Videos, die Demo, die meisten Shinki-Bausteine und die meisten Testinhalte.

## Kennzahlen

| | letztes Audit | jetzt |
|---|---|---|
| Quelldateien | 456 | 461 |
| Einträge in der Bestandsliste | 41 | 41 |
| größte Datei (Zeilen) | 9563, ohne Tests 950 | 9562, ohne Tests 950 |
| längste Funktion (Zeilen) | 253, ohne Tests 64 | 253, ohne Tests 64 |

Die Strukturprüfung meldet keinen Verstoß. Von den 41 Einträgen der Bestandsliste liegen 30 in Tests, davon 19 im großen Oberflächentest. Fremdcode und die in der Bestandsliste ausgenommenen Kante-Dateien zählen bei den Größen nicht mit.

## Funde

### 1. Welche Angaben Abgleich und Sicherung mitnehmen, steht in einer eigenen Liste, die kein Test mit der Datenbank vergleicht

Bekommt eine Notiz oder ein Kurs später eine neue Angabe, muss sie in der Datenbank und noch einmal in dieser Liste eingetragen werden. Wird die Liste vergessen, geht die Angabe beim Abgleich zwischen Geräten und beim Einspielen einer Sicherung verloren, ohne Meldung. Der Test der Sicherung würde es nicht bemerken, weil er mit derselben Liste vergleicht. Im heutigen Stand ist kein solcher Fehler aufgefallen; teurer wird jede Erweiterung der gespeicherten Daten.

Vorschlag: ein Test, der die Spalten der echten Datenbank mit der Liste vergleicht und bei einer Abweichung fehlschlägt. Aufwand klein. Risiko gering, es kommt nur ein Test dazu.

Beleg: Listen `app/store/practicelog.cpp:448`, `app/store/coursebook.cpp:671`; Datenbank `app/store/practicelog.cpp:74-99`, `app/store/coursebook.cpp:109-141`; Vergleich im Test `app/tests/tst_backup.cpp:131-150`

### 2. Welcher Tag heute ist, fragen mehrere Stellen selbst, und nicht alle bemerken den Tageswechsel

Eine Stelle der App meldet, wenn ein neuer Tag beginnt. Die Tage bis zur nächsten Prüfung und bis zu einem Kurs hängen aber nicht daran. Bleibt eine dieser Seiten über Mitternacht offen, zeigt sie nach dem Code weiter die Zahl von gestern oder einen Termin, der schon vorbei ist, bis sich Kurse oder Grade ändern oder die Seite neu geöffnet wird; das Startmenü rechnet dagegen neu. Das ist aus dem Code gelesen, nicht ausprobiert. Einen Test für diesen Fall habe ich nicht gefunden. Jede neue Anzeige mit „in 5 Tagen“ kann denselben Fehler wieder bekommen.

Vorschlag: Alle Berechnungen bekommen den heutigen Tag von der einen Stelle, die den Wechsel meldet, mit einem Test für den Tageswechsel. Aufwand klein bis mittel. Risiko gering bis mittel: Die Berechnungen haben Tests, der Wechsel über Mitternacht bei Prüfungen und Kursen nach meiner Suche nicht.

Beleg: Meldung `app/services/practice.cpp:29-34`; eigene Abfragen `app/services/mygrades.cpp:181`, `app/services/courses.cpp:140`, `app/qml/coursedays.js:21`; Anzeigen `app/qml/TodayPage.qml:43`, `app/qml/ExamPage.qml:33`, `app/qml/StatsPage.qml:36`, `app/qml/GradesPage.qml:66`, `app/qml/CourseRow.qml:16`, `app/qml/CoursesPage.qml:30-33`, `app/qml/CoursePage.qml:108`; Startmenü `app/services/startboard.cpp:402`

### 3. Jede Seite baut ihren Rahmen und ihre Fehlerzeile selbst

Den Anschluss an den gewählten Stil schreiben 30 Dateien einzeln hin, den Hintergrund 31 und die Lesebreite auf dem Tablet 16. Die rote Fehlerzeile steht neunmal gleich da und unterscheidet sich nur darin, wessen Fehler sie zeigt. Soll sich daran etwas ändern, etwa Fehler auffälliger werden, sind viele Dateien anzufassen, und eine vergessene fällt erst beim Hinsehen auf.

Vorschlag: eine gemeinsame Grundseite und ein gemeinsamer Baustein für die Fehlerzeile, die Fehlerzeile zuerst. Aufwand für die Fehlerzeile klein, für die Grundseite mittel. Risiko gering: Der Oberflächentest soll nach den Regeln des Repos jede Seite öffnen.

Beleg: Rahmen z. B. `app/qml/ExamPage.qml:19-20`, Lesebreite `app/qml/ExamPage.qml:39`; Fehlerzeile `app/qml/CoursePage.qml:350`, `app/qml/CoursesPage.qml:94`, `app/qml/ExamEndPage.qml:121`, `app/qml/GradesPage.qml:41`, `app/qml/NotebooksPage.qml:32`, `app/qml/NotesPage.qml:117`, `app/qml/RatingRow.qml:29`, `app/qml/TechniquePickerPage.qml:95`, `app/qml/VideosPage.qml:255`

### 4. Die Regeln schicken jede neue Seite weiter in den größten Test

Der große Oberflächentest hat 9562 Zeilen und 249 Testfälle. Seit dem letzten Audit gibt es eine gemeinsame Grundlage für kleine Testdateien, die schon elf Dateien nutzen, aber beide Anleitungen des Repos nennen für neue Seiten weiter den großen Test. So wächst er mit jeder Seite, und einen Fehler darin zu finden dauert länger.

Vorschlag: In den Anleitungen eine eigene kleine Testdatei je neuer Seite vorschreiben und die alten Fälle nach und nach themenweise herausziehen. Die Änderung in `agent.md` ist eine Regeländerung und braucht die Zustimmung des Eigentümers. Aufwand für die Regel klein, für das Aufteilen groß. Risiko gering bis mittel: Es ändern sich nur Tests, beim Verschieben kann aber ein Fall verloren gehen.

Beleg: `app/tests/qml/tst_ui.qml`, `app/tests/qml/PageCase.qml`, `ARCHITECTURE.md:78`, `agent.md:50-51`

## Sicherheit

Entfällt, weil Mitori nur selbst Verbindungen aufbaut und keine von anderen Geräten annimmt. (Gesucht nach Code, der Verbindungen annimmt: Er kommt nur in Tests vor, die einen Server auf demselben Rechner nachstellen.)

## Seit dem letzten Audit

Alle zehn Funde vom 23.12.2026 (Stand 06cde66) sind am Code nachgeprüft und behoben:

1. Die Prüfungsseiten fragen vor dem Verlassen nach, auch beim Schließen des Fensters (#229, #230).
2. Das Ersetzen der eigenen Daten durch eine Sicherung steht an einer Stelle (#227).
3. Die Aufteilung der fälligen Techniken, die letzten 30 Tage und der Durchschnitt werden an einer Stelle berechnet (#232).
4. Die Angaben einer Notiz und eines Hefteintrags stehen für alle Leseabfragen einmal da (#228).
5. Speichern und Neuladen der Übungsdaten laufen über gemeinsame Funktionen (#236).
6. Die ungenutzten Bausteine sind entfernt (#235). Die ungenutzten Einstellungen der Diagramme sind geblieben, siehe unten.
7. Die Sonderregeln einzelner Disziplinen fragt die Oberfläche bei den Diensten ab (#234).
8. Den Wechsel der Datensprache meldet eine Stelle (#231).
9. Kleine Oberflächentests haben eine gemeinsame Grundlage (#238). Der große Test nutzt sie nicht, wie damals vorgeschlagen.
10. Die angefangene Notiz im Player liegt an einer Stelle (#233).

Weiter offen, ohne eigenen Fund:

- Ob die drei Diagramme im Stil Shinki Kopien bleiben, samt ihren ungenutzten Einstellungen.
- Sechs Dienste schreiben, verschieben oder löschen Dateien selbst, und einige Feldnamen des Katalogs werden außerhalb gelesen. Beides steht als bekannte Abweichung in `ARCHITECTURE.md`.
- Die Datei für die Suche hat vier Aufgaben (`app/services/searchkey.h`, 471 Zeilen). Aufteilen, wenn dort ohnehin gearbeitet wird.
- Neu: Die Seite für Sicherung und Abgleich enthält beide Themen (`app/qml/BackupPage.qml`, 566 Zeilen). Den Abgleich in eine eigene Datei ziehen, wenn dort ohnehin gearbeitet wird.

Vom Eigentümer abgelehnt: keiner, soweit das Repo es zeigt.
