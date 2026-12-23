# Code-Audit mitori-app, 23.12.2026, Stand f08422e

## Urteil

Das Repo ist gut wartbar, und es ist besser geworden: Alle zehn Funde des letzten Audits sind im Kern behoben, die Bestandsliste ist von 53 auf 44 Einträge gesunken, und der Videospieler hat statt 1713 noch 465 Zeilen. Die Schichten halten bis auf zwei bekannte Abweichungen: Sechs Dienste gehen selbst an Dateien, und einige Feldnamen des Katalogs werden außerhalb gelesen. Die meisten Regeln stehen an einer Stelle. Was bleibt, sind kleinere Regeln, die noch in mehreren Seiten stehen, und zwei Stellen, an denen eine Erweiterung teuer wird: die Suche und die eigenen Grade.

Kein Fund sollte das Release 0.4.2 aufhalten. Sichtbar für Nutzer ist nur eine Kleinigkeit in Fund 1: Ein Hinweis kann veraltet stehen bleiben. Das Audit hat den Code gelesen und die Strukturprüfung laufen lassen (448 Dateien, kein Verstoß); die Tests liefen dabei nicht.

## Kennzahlen

| | letztes Audit | jetzt |
|---|---|---|
| Quelldateien | 397 | 448 |
| Einträge in der Bestandsliste | 53 | 44 |
| größte Datei (Zeilen) | 9563 (Oberflächentest); ohne Tests 1713 (Videospieler) | 9563 (Oberflächentest); ohne Tests 950 (Raster-Diagramm im Stil Shinki) |
| längste Funktion (Zeilen) | 253 (ein Testfall); ohne Tests 149 | 253 (derselbe Testfall); ohne Tests 91 (Einlesen der Lernpakete) |

Die Zahl der Dateien ist gestiegen, weil große Dateien aufgeteilt wurden und neue Tests eigene Dateien bekommen haben.

## Funde

### 1. Ob das Video einer Technik auf dem Gerät liegt, entscheiden fünf Stellen der Oberfläche und eine im Dienst selbst.

Behoben: #208

Wer diese Regel ändert, muss alle sechs Stellen finden. Eine ist schon abgewichen: Die Seite „Heute“ beobachtet als einzige Seite nicht, ob Videos dazukommen oder wegfallen. Ihr Hinweis, wie viele Techniken ohne Video sind, kann deshalb veraltet stehen bleiben, solange die Seite offen ist und sich sonst nichts ändert. Auch die Liste der Videos, die nacheinander laufen, wird zweimal nach derselben Regel gebaut, einmal für das Programm und einmal für Lernpakete.

Vorschlag: Der Dienst für Videos beantwortet die Frage für eine ganze Zeile, und alle Stellen fragen ihn. Aufwand klein. Risiko gering, der Oberflächentest prüft Listen und Technikblatt; für das Nachziehen auf der Seite „Heute“ gehört ein Testfall dazu.

Beleg: `app/qml/TodayPage.qml:39`, `app/qml/LessonPackagePage.qml:39`, `app/qml/ProgrammePage.qml:658`, `app/qml/TechniqueBody.qml:31`, `app/qml/playlists.js:13`, `app/services/library.cpp:45`

### 2. Das Verschieben der Videos kennt den Namen des Zwischenordners, den das Laden anlegt.

Behoben: #210

Solange ein Paket lädt, darf niemand die Videos verschieben. Das Verschieben erkennt ein laufendes Laden an der Endung eines Ordners, und diese Endung steht getrennt in beiden Dateien. Wer sie beim Laden ändert, schaltet die Sperre ab. Der Test der Sperre legt den Ordner mit fest eingetragener Endung an und bliebe grün; nur zwei Tests des Ladens schlügen fehl, und sie sagen nichts über die Sperre.

Vorschlag: Der Teil, der das Laden besorgt, beantwortet auch die Frage, ob gerade etwas lädt. Das Verschieben und sein Test benutzen diese Antwort. Aufwand klein. Risiko gering, Tests für Laden und Verschieben sind vorhanden.

Beleg: `app/services/storage.cpp:191-200`, `app/store/bundleload.cpp:24`, `app/tests/tst_storage.cpp:137`

### 3. Was nach einer Wiederherstellung geschehen muss, wissen die Seiten, und die Liste der Datenarten steht dort doppelt.

Behoben: #211

Nach dem Ersetzen aller Daten durch eine Sicherung muss dem Abgleich zwischen Geräten gesagt werden, dass die Daten neu sind. Diesen Schritt macht die Seite für Sicherungen. Eine zweite Stelle, die Daten ersetzt, könnte ihn vergessen, und er schützt die Daten des Nutzers. Auch das Neuladen von Übungen und Lehrgängen ist zweimal verdrahtet, einmal nach dem Abgleich und einmal nach der Wiederherstellung.

Kommt eine neue Art von Daten dazu, muss sie außerdem in zwei gleichen Listen derselben Seite und in der Zusammenfassung des Dienstes ergänzt werden. Fehlt sie in einer Liste, nennt die Vorschau sie nicht.

Vorschlag: Die Liste steht einmal, und Folgeschritte wie das Neuladen werden an einer gemeinsamen Stelle unterhalb der Seiten verbunden. Aufwand klein bis mittel. Risiko mittel, weil es um Nutzerdaten geht; Tests für Sicherung und Abgleich sind vorhanden.

Beleg: `app/qml/BackupPage.qml:346-359`, `app/qml/BackupPage.qml:376-378`, `app/qml/BackupPage.qml:408-410`, `app/qml/BackupPage.qml:570-576`, `app/qml/Main.qml:267-273`, `app/services/backup.cpp:316-323`

### 4. Notizen zu Techniken und zu Lehrgängen teilen sich noch nicht alles.

Erster Teil (Eingabezeile) behoben: #207. Zweiter Teil (Techniken nicht mehr im Programm) offen.

Zwei Reste sind vom letzten Aufräumen geblieben. Die Eingabezeile mit Textfeld, Foto und Hinzufügen steht auf beiden Seiten fast gleich. Eine Verbesserung am Eingeben muss also zweimal gemacht werden.

Der zweite Rest betrifft Techniken, die es im Programm nicht mehr gibt. Diesen Fall behandeln sechs Dateien jeweils selbst, mit demselben Satz und verschieden gebautem Ersatzeintrag. Eine neue Seite, die Techniken zeigt, muss den Fall kennen und wieder nachbauen.

Vorschlag: Eine gemeinsame Eingabezeile, und das Programm liefert für eine unbekannte Technik selbst den Ersatz. Aufwand klein, am besten zwei PRs. Risiko gering, Tests für Notizen und Lehrgänge sind vorhanden.

Beleg: `app/qml/CoursePage.qml:428-461`, `app/qml/NotesPage.qml:219-252`, `app/qml/AllNotesPage.qml:271`, `app/qml/SearchPage.qml:509`, `app/qml/CoursePage.qml:404-408`, `app/qml/TechniquePickerPage.qml:112`, `app/services/courses.cpp:422`, `app/services/allnotes.cpp:121`

### 5. In der Suche ist jede Art von Treffer an vielen Stellen einzeln ausgeschrieben.

Die Suche findet Wörter, Techniken, Notizen, Kommentare und Einträge aus Lehrgängen. Jede Art kommt beim Sammeln, beim Bauen der Liste, bei der Meldung „nichts gefunden“, bei Text und Untertitel und beim Öffnen eigens vor. Vier Blöcke beim Bauen der Liste sind fast gleich. Wer eine sechste Art hinzufügt, etwa Lernpakete, muss die ganze Seite lesen und an all diesen Stellen ergänzen.

Vorschlag: Je Art eine Beschreibung mit Überschrift, Text, Untertitel und dem, was beim Antippen geschieht; die Seite geht nur noch diese Beschreibungen durch. Aufwand mittel. Risiko gering, der Oberflächentest und ein eigener Test für die Trefferzeilen sind vorhanden.

Beleg: `app/qml/SearchPage.qml:55`, `app/qml/SearchPage.qml:80-104`, `app/qml/SearchPage.qml:289-290`, `app/qml/SearchPage.qml:321`, `app/qml/SearchPage.qml:466`, `app/qml/SearchPage.qml:483`, `app/qml/SearchPage.qml:514`

### 6. Die eigenen Grade haben eine eigene Datei, hängen aber weiter am Inneren der Lehrgänge.

Behoben: #209

Beim letzten Aufräumen kamen die eigenen Grade aus der Datei der Lehrgänge heraus. Sie greifen aber durch eine Ausnahme direkt auf deren private Daten zu. Wer die Lehrgänge umbaut, muss deshalb weiter beide Dateien lesen. Die Liste der Grade mit Name und Wartezeit bauen zudem die Lehrgänge zusammen, obwohl alles darin aus dem Katalog kommt und sie dort fast nur für die eigenen Grade gebraucht wird.

Vorschlag: Die Liste der Grade mit Name und Wartezeit wandert in den Katalog, und beide Dienste bekommen dieselbe geöffnete Datenbank, statt dass einer in den anderen greift. Aufwand mittel. Risiko gering bis mittel, der Test für Lehrgänge deckt auch die Wartezeiten der Grade ab.

Beleg: `app/services/courses.h:141`, `app/services/courses.h:148-156`, `app/services/courses.cpp:429-454`, `app/services/mygrades.cpp:39`, `app/services/mygrades.cpp:56`, `app/services/mygrades.cpp:101`

### 7. In der Bestandsliste haben zwei Funktionen eine natürliche Trennstelle; der Rest ist überwiegend in Ordnung.

Behoben: #206

Das Einlesen der Lernpakete ist mit 91 Zeilen die längste Funktion außerhalb der Tests. Sie liest jedes Paket und baut zugleich das Verzeichnis, wo eine Technik vorkommt; das sind zwei Schritte. Das Zusammenführen einer Sicherung mischt das eigentliche Zusammenführen, das Übernehmen der Fotos und die Zahlen für die Vorschau. Das Übernehmen der Fotos steht ähnlich auch beim Ersetzen der Daten.

In Ordnung sind die Leser für Kalender und Netzlaufwerk, das Zusammenführen einzelner Tabellen und die Zeichenbehandlung der Suche: Sie sind lang, weil ihre Aufgabe viele Fälle hat. Der große Oberflächentest ist nicht gewachsen, neue Fälle kommen in eigene Dateien. Das ist der richtige Weg.

Vorschlag: Beide Funktionen teilen, wenn ohnehin daran gearbeitet wird; ein eigener Anlass ist nicht nötig. Aufwand je klein. Risiko gering, Tests für Lernpakete und Sicherung sind vorhanden.

Offen für den Eigentümer, wie beim letzten Mal: Drei Diagramme von Shinki sind aus Kante kopiert und seither teils angepasst. Der Grundsatz in `shinki/README.md`, dass Kante und Shinki getrennt bleiben, spricht für eigene Fassungen, und dieselbe Datei führt die drei Diagramme als eigene Bausteine von Shinki. Offen ist höchstens, ob die Kopien so bleiben sollen; #206 lässt sie, wie sie sind.

Beleg: `structure.baseline`, `app/catalog/lessons.cpp:82`, `app/services/backup.cpp:196-250`, `app/services/backup.cpp:253-329`, `shinki/qml/Shinki/ShinkiHeatGrid.qml`, `shinki/qml/Shinki/ShinkiBarChart.qml`, `shinki/qml/Shinki/ShinkiCalendarHeatmap.qml`

## Sicherheit

Entfällt, weil Mitori nur selbst Verbindungen aufbaut und keine von anderen Geräten annimmt.

## Seit dem letzten Audit

Alle zehn Funde vom 22.12.2026 (Stand 0673efa) sind am Code nachgeprüft. Im Kern sind alle behoben, bei sechs bleibt ein Rest:

1. Das Technikblatt öffnet seine Seiten selbst: behoben (#193). Rest: die Frage nach dem Video, siehe Fund 1.
2. Die Stufen eines Übungstags und der Verweis auf die DVD stehen an einer Stelle: behoben (#194).
3. Die Notizlisten bestehen aus gemeinsamen Teilen: behoben (#200). Rest: die Eingabezeile, siehe Fund 4.
4. Beide Blätter haben einen gemeinsamen Rahmen: behoben (#201).
5. Das Schreiben in eine gewählte Datei steht an einer Stelle: behoben (#195).
6. Die beiden Datenbanken teilen sich Öffnen, Umbau und Kopie, und der Abgleich greift nicht mehr selbst hinein: behoben (#196, #197).
7. Der Katalog beantwortet die wichtigen Fragen selbst: behoben (#202). Rest: Einige Feldnamen werden noch außerhalb gelesen, das steht als bekannte Abweichung in `ARCHITECTURE.md`. Vier Dienste prüfen den Sprachwechsel außerdem noch mit demselben Block (`app/services/programme.cpp:63`, `app/services/courses.cpp:75`, `app/services/glossary.cpp:41`, `app/services/bundles.cpp:82`).
8. Das Laden eines Pakets ist eigenständig und in kleine Schritte geteilt: behoben (#198). Rest: der Name des Zwischenordners, siehe Fund 2.
9. Videospieler, Programmseite, Lehrgänge und Programm sind aufgeteilt: behoben (#202, #203). Rest: die eigenen Grade, siehe Fund 6, und die offene Entscheidung zu den Diagrammen, siehe Fund 7.
10. Die drei einzeln genannten Abweichungen vom beschriebenen Aufbau sind beseitigt, und keine Seite spricht den Stil Kante mehr direkt an: behoben (#199). Rest: Sechs Dienste (`backup`, `courses`, `media`, `practice`, `storage`, `syncjob`) schreiben, verschieben oder löschen Dateien weiter selbst, statt die Speicherschicht zu fragen. Das steht als bekannte Abweichung in `ARCHITECTURE.md`; ob es so bleibt, ist noch nicht entschieden.

Vom Eigentümer abgelehnt: keiner, soweit das Repo es zeigt.
