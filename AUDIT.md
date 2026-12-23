# Code-Audit mitori-app, 22.12.2026, Stand 0673efa

## Urteil
Mitori ist gut wartbar und steht besser da als beim letzten Audit: Acht der zehn Funde sind behoben, zwei zum Teil, und die Bestandsliste ist von 58 auf 53 Einträge geschrumpft, obwohl 31 Quelldateien dazugekommen sind. Die Schichten halten: Die Speicherschicht ruft keinen Dienst auf, und die Seiten greifen nicht selbst auf Netz oder Einstellungen zu. Teurer als nötig bleibt die nächste Änderung dort, wo Seiten dasselbe Verhalten einzeln verdrahten und wo Dienste Dateien und Programmdaten von Hand behandeln. Nichts davon muss vor dem Release 0.4.2 geschehen.

## Kennzahlen
| | letztes Audit | jetzt |
|---|---|---|
| Quelldateien | 366 | 397 |
| Einträge in der Bestandsliste | 58 | 53 |
| größte Datei (Zeilen) | 9560 (der Oberflächentest); ohne Tests 1715 (der Videospieler) | 9563 (der Oberflächentest); ohne Tests 1713 (der Videospieler) |
| längste Funktion (Zeilen) | 254 (ein Testfall); ohne Tests 149 | 253 (ein Testfall); ohne Tests 149 (das Laden der Videopakete) |

## Funde

### 1. Fünf Seiten verdrahten das Blatt einer Technik jede für sich.
Behoben: #193

Tippt man auf eine Technik, öffnet sich ein Blatt mit Bewertung, Notizen, Kommentar und Video. Programm, Landkarte, Suche, Lernpaket und „Heute“ schreiben jeweils selbst auf, wohin dessen Knöpfe führen. Programm und Landkarte tun das für ihren Bereich neben der Liste noch einmal. Auch die Frage „Ist das Video auf dem Gerät?“ steht in jeder dieser Seiten und zweimal im Blatt selbst. Die Fassungen weichen schon ab: Programm und Lernpaket achten auf einen geänderten Videoordner, die anderen nicht. Ein neuer Knopf im Blatt muss deshalb an mindestens fünf Stellen angeschlossen werden.

Vorschlag: Das Blatt prüft selbst, ob das Video da ist, und öffnet Notizen, Kommentar, Videos und Spieler selbst; eine Seite übergibt nur noch die Technik.

Aufwand klein. Risiko gering, der Oberflächentest öffnet das Blatt in vielen Fällen.

Beleg: `app/qml/ProgrammePage.qml:583`, `app/qml/ProgrammePage.qml:573`, `app/qml/ProgrammePage.qml:947`, `app/qml/TechniqueMapPage.qml:468`, `app/qml/TechniqueMapPage.qml:344`, `app/qml/TechniqueMapPage.qml:381`, `app/qml/SearchPage.qml:523`, `app/qml/SearchPage.qml:534`, `app/qml/LessonPackagePage.qml:38`, `app/qml/LessonPackagePage.qml:177`, `app/qml/TodayPage.qml:67`, `app/qml/TodayPage.qml:329`, `app/qml/TechniqueSheet.qml:98`, `app/qml/TechniqueSheet.qml:103`.

### 2. Die Stufen der Übungstage und die Adresse des DVD-Verkaufs stehen in mehreren Seiten fest eingetragen.
Behoben: #194

Die Farbe eines Übungstags folgt einer Skala: 1–2, 3–5, 6–9, ab 10 Techniken. Diese Grenzen stehen viermal im Code, die Legende dazu dreimal. Wer die Skala ändert und eine Stelle übersieht, zeigt denselben Tag auf zwei Seiten in verschiedenen Farben, oder die Legende passt nicht mehr. Die Internetadresse des DVD-Verkaufs steht ebenso in drei Seiten.

Vorschlag: Eine kleine gemeinsame Hilfsdatei liefert Grenzen, Stufe und Legende, eine zweite Stelle die Adresse.

Aufwand klein. Risiko gering, der Oberflächentest prüft Kalender und Legende der Seite „Heute“; für die übrigen Seiten einen kurzen Fall ergänzen.

Beleg: `app/qml/StartDays.qml:18`, `app/qml/StatsPage.qml:54`, `app/qml/StatsPage.qml:162`, `app/qml/TodayPage.qml:205`, `app/qml/TodayPage.qml:230`, `app/qml/YearsPage.qml:45`, `app/qml/YearsPage.qml:79`, `app/qml/ProgrammePage.qml:373`, `app/qml/TechniqueBody.qml:274`, `app/qml/VideosPage.qml:202`.

### 3. Notizen zu einer Technik und Einträge im Lehrgangsheft sind zwei Bauten für dasselbe.
Behoben: #200

Beide Seiten ordnen Notizen nach Tagen und fragen beim Verlassen mit angefangenem Text nach, jede mit eigenem, fast gleichem Code. Auch die Regel, wie eine Notiz ohne Text heißt („Foto“ oder „Sprachnotiz“), steht fünfmal in der Oberfläche. Käme eine weitere Art von Anhang dazu, etwa ein kurzes Video, müsste man alle fünf Stellen finden. Jede übersehene zeigte eine leere Zeile.

Vorschlag: Zuerst eine gemeinsame Funktion für den Namen einer Notiz ohne Text, danach ein gemeinsamer Baustein für die nach Tagen geordnete Liste.

Aufwand klein für den ersten Schritt, mittel für den zweiten. Risiko gering, der Oberflächentest prüft Notizen mit Foto und Sprachnotiz.

Beleg: `app/qml/NotesPage.qml:331`, `app/qml/CoursePage.qml:568`, `app/qml/AllNotesPage.qml:218`, `app/qml/NoteRow.qml:64`, `app/qml/TechniqueBody.qml:243`, `app/qml/NotesPage.qml:36`, `app/qml/CoursePage.qml:86`, `app/qml/NotesPage.qml:92`, `app/qml/CoursePage.qml:150`.

### 4. Der Rahmen des Technik-Blatts ist für das Blatt zum Exportieren abgeschrieben.
Behoben: #201

Beide Blätter kommen im Stil Shinki von unten und stehen sonst in der Mitte. Größe, Lage, Hintergrund, Kopf mit Schließknopf und das Blättern mit der Tastatur stehen in beiden Dateien fast gleich. Darin stecken auch Umwege um Eigenheiten der benutzten Oberflächenbibliothek. Ändert sich diese, muss jede Korrektur zweimal gemacht werden, und ein drittes Blatt wäre die nächste Kopie.

Vorschlag: Ein gemeinsamer Baustein „Blatt“ mit Rahmen, Kopf und Tasten; beide Blätter liefern nur ihren Inhalt.

Aufwand klein. Risiko gering, beide Blätter haben Fälle im Oberflächentest.

Beleg: `app/qml/TechniqueSheet.qml:24-83`, `app/qml/TechniqueBody.qml:56`, `app/qml/TechniqueBody.qml:75`, `app/qml/ExportSheet.qml:28-80`, `app/qml/ExportSheet.qml:89`.

### 5. Das Schreiben in eine vom Nutzer gewählte Datei ist zweimal gebaut.
Behoben: #195

Sicherung und Export eines Lehrgangshefts tun dasselbe: die gewählte Datei öffnen, schreiben, eine volle Platte erkennen und eine halbfertige Datei wieder löschen. Gerade der Umgang mit Fehlern ist heikel, und eine Korrektur an einer Stelle erreicht die andere nicht. Der Bauplan des Repos gibt den Umgang mit Dateien außerdem der Speicherschicht, hier liegt er in den Diensten.

Vorschlag: Ein Baustein „Zieldatei“ in der Speicherschicht, dem beide Dienste nur sagen, was hineingeschrieben wird.

Aufwand klein. Risiko gering, `tst_backup` und `tst_export` prüfen beide Wege.

Beleg: `app/services/backup.cpp:87-114`, `app/services/courses.cpp:649-671`.

### 6. Die beiden Datenbanken haben dasselbe Grundgerüst in zwei Kopien, und die Auswahl bei Konflikten behandelt sie weiter einzeln.
Zum Teil behoben: #196 (das Grundgerüst; offen: die Auswahl bei Konflikten)

Übungsprotokoll und Lehrgangshefte öffnen, prüfen und kopieren ihre Datei mit fast wortgleichem Code. Eine Abweichung gibt es schon: Die Lehrgangshefte legen ihre ersten Tabellen in einem Schritt an, der ganz oder gar nicht gilt, das Übungsprotokoll nicht. Seit dem letzten Audit laufen Kopieren und Zusammenführen über einen gemeinsamen Baustein. Nur die Seite „Konflikte“ geht daran vorbei und hat für jede Datenbank einen eigenen Zweig. Eine dritte Datenbank wäre die dritte Kopie.

Vorschlag: Ein gemeinsames Grundgerüst für Öffnen, Versionsprüfung und Kopie, und die Auswahl bei Konflikten wandert in den vorhandenen Baustein „Nutzerdaten“.

Aufwand klein bis mittel, zwei PRs. Risiko gering bis mittel, weil es um Nutzerdaten geht; `tst_practice`, `tst_courses`, `tst_backup` und `tst_sync` gibt es.

Beleg: `app/store/practicelog.cpp:46`, `app/store/practicelog.cpp:64-94`, `app/store/practicelog.cpp:524`, `app/store/coursebook.cpp:87`, `app/store/coursebook.cpp:116-148`, `app/store/coursebook.cpp:658`, `app/store/userdata.h`, `app/services/sync.cpp:329-336`, `app/services/sync.cpp:361-375`.

### 7. Der Rest des alten Fundes 8: Dienste und Seiten lesen Programmdaten noch mit Feldnamen, und sieben Dienste warten einzeln auf einen Sprachwechsel.
Behoben: #202

Disziplin und Grad fragen die Dienste inzwischen beim Katalog ab, also bei dem Teil, der die Programmdaten einliest. Felder wie Kurzname, Wartezeit, Gruppen und Techniken lesen sie weiter direkt unter dem Namen aus der Datendatei. Sechs Seiten tun das mit dem Kurznamen ebenso. Wird ein Feld umbenannt, meldet das beim Bauen niemand; die App zeigt dann Lücken. Das Programm durchläuft zudem alle Disziplinen und Grade an zwei Stellen mit eigenem Code. Einen Sprachwechsel muss jeder neue Dienst mit Texten aus dem Katalog selbst bemerken.

Vorschlag: Der Katalog beantwortet auch diese Fragen und meldet den Sprachwechsel selbst; im Programm bleibt ein einziger Durchlauf.

Aufwand mittel, zwei bis drei PRs. Risiko gering, für Katalog, Programm, Lehrgänge, Startseite, Glossar, Pakete und Notizübersicht gibt es Tests.

Beleg: `app/services/courses.cpp:441`, `app/services/programme.cpp:264-317`, `app/services/programme.cpp:369`, `app/services/programme.cpp:724`, `app/services/programme.cpp:787`, `app/services/startboard.cpp:492`, `app/qml/ChoiceBar.qml:10`, `app/qml/AllNotesPage.qml:69`, `app/qml/CoursesPage.qml:46`, `app/qml/GradesPage.qml:78`, `app/qml/StartPage.qml:697`, `app/qml/YearsPage.qml:71`, `app/services/glossary.cpp:50`, `app/services/courses.cpp:93`, `app/services/library.cpp:28`, `app/services/practice.cpp:45`, `app/services/bundles.cpp:199`, `app/services/allnotes.cpp:55`, `app/services/programme.cpp:155`.

### 8. Das Laden der Videopakete steckt in einer einzigen langen Funktion im Dienst.
Behoben: #198

Diese Funktion setzt ein fertiges Paket ein, prüft und fordert die nächste Datei an und wertet die Antwort aus. Sie ist mit 149 Zeilen die längste außerhalb der Tests und hat dreimal so viele Verzweigungen, wie die Strukturprüfung erlaubt. Die Schritte nach einer geladenen Datei stehen darin dreimal, je einmal für Inhalt, Untertitel und Video. Wer eine neue Dateiart oder das Fortsetzen eines abgebrochenen Downloads einbaut, muss das Ganze verstehen. Netz und Dateien gehören nach dem Bauplan in die Speicherschicht. Die Suche nach dem nächsten vorhandenen Ordner für den freien Platz ist außerdem doppelt gebaut.

Vorschlag: Zuerst die Funktion in ihre drei Schritte teilen, danach Laden und Einsetzen als eigenen Baustein in die Speicherschicht legen.

Aufwand mittel, zwei PRs. Risiko gering bis mittel, `tst_bundles` und `tst_storage` gibt es, aber ein Fehler träfe geladene Videos.

Beleg: `app/services/bundles.cpp:500-648`, `app/services/bundles.cpp:623`, `app/services/bundles.cpp:632`, `app/services/bundles.cpp:643`, `app/services/bundles.cpp:722`, `app/services/storage.cpp:21`.

### 9. Bestandsliste: vier große Dateien haben eine klare Trennstelle, der Rest kann bleiben.
Behoben: #202, #203

Die Bestandsliste nennt, was heute über einer Grenze der Strukturprüfung liegt. In großen Dateien mit mehreren Aufgaben dauert jede Änderung länger, weil man mehr lesen und mehr mitprüfen muss.

An einer Naht trennen sich:
- Der Videospieler (1713 Zeilen) enthält das Abspielen, elf kleine Bedienteile und drei Anordnungen: Telefon hochkant, Telefon quer und die übrige Ansicht. Eine Datei je Anordnung und eine für die Bedienteile. Aufwand mittel.
- Der Dienst für Lehrgänge (804 Zeilen) führt auch die eigenen Grade mit Wartezeiten und Prüfungsplan. Daraus wird ein eigener Dienst. Aufwand mittel.
- Der Dienst für das Programm (842 Zeilen): Die Vorschlagssuche und die Landkarte lassen sich je als eigene Einheit herausnehmen. Aufwand klein je Teil.
- Die Programmseite (949 Zeilen): Die Tastenführung durch die Liste und der Bereich neben der Liste werden eigene Bausteine. Aufwand mittel.

Der Oberflächentest (9563 Zeilen) wächst kaum noch, weil neue Fälle in eigene Dateien gehen. Es genügt, beim nächsten größeren Umbau einer Seite deren Fälle mit herauszuziehen.

Bleiben können die Schritte, mit denen die Datenbanken von Version zu Version wachsen, die Zeichentabellen der Suche, die Leser für Kalender und Online-Ordner und die nach Themen getrennten C++-Tests.

Offen für den Eigentümer, wie beim letzten Mal: Drei Diagramme von Shinki sind fast wörtliche Kopien aus Kante. Sie schrumpfen nur, wenn Kante Farben und Schriften dort einstellbar macht.

Risiko gering, wo nur verschoben wird; für alle vier Dateien gibt es Tests.

Beleg: `structure.baseline`, `app/qml/PlayerView.qml:391-577`, `app/qml/PlayerView.qml:856`, `app/qml/PlayerView.qml:1158`, `app/qml/PlayerView.qml:1479`, `app/services/courses.cpp:435-624`, `app/services/programme.cpp:633`, `app/services/programme.cpp:746`, `app/qml/ProgrammePage.qml:625`, `app/qml/ProgrammePage.qml:785`, `shinki/qml/Shinki/ShinkiHeatGrid.qml`.

### 10. Der Bauplan führt Abweichungen auf, über die noch niemand entschieden hat.
Behoben: #199

`ARCHITECTURE.md` beschreibt, wie das Repo gebaut sein soll, und nennt am Ende, wo der Code davon abweicht. Drei Punkte stehen in keinem anderen Fund (ein vierter, Dienste mit eigenem Zugriff auf Dateien, nur zum Teil in Fund 5 und 8):
- Die Regel, was wann wieder geübt werden soll, und die Aufbereitung der Suchtexte liegen in der Speicherschicht, obwohl sie nichts speichern.
- Zwei Dateien der Oberfläche sprechen den Stil Kante direkt an, statt über die Zwischenschicht zu gehen.
- Drei Dienste unterscheiden selbst zwischen Android und Linux, obwohl es dafür eine eigene Schicht gibt.

Solange das offen ist, weiß niemand bei neuem Code, ob die Regel oder die Abweichung gilt.

Vorschlag: Der Eigentümer entscheidet je Punkt, ob er als erlaubte Ausnahme in den Bauplan kommt oder der Code umzieht.

Aufwand klein. Risiko gering: Die Ausnahmen sind nur Text, und für die Übungsregel gibt es `tst_schedule`.

Beleg: `ARCHITECTURE.md:89-103`, `app/store/schedule.h`, `app/store/searchkey.h`, `app/qml/Main.qml:3`, `app/qml/LookSample.qml:4`, `app/services/saveplace.cpp:13`, `app/services/storage.cpp:96`, `app/services/appearance.cpp:140`.

## Seit dem letzten Audit
Behoben, am Code geprüft:
- Fund 1, die Dateilisten der Tests: #176. Die Tests binden jetzt die Bibliothek der App ein.
- Fund 2, die beiden Datenbanken an sechs Stellen: #177. Sicherung und Abgleich nutzen den Baustein „Nutzerdaten“; ein kleiner Rest steht in Fund 6.
- Fund 3, das doppelte Laden mit Ablage: #178. Lehrgangskalender, Paketliste und der Hinweis auf neue Versionen nutzen denselben Baustein.
- Fund 4, der Name einer Technik: #180.
- Fund 5, der kleine Spieler: #181.
- Fund 6, der Filter von „Alle Notizen“: #182.
- Fund 7, der Schutz bei offener Bildschirmtastatur: #183.
- Fund 9, der fehlende Bauplan: #167.

Zum Teil behoben:
- Fund 8, die rohen Programmdaten: #184 hat die Suche nach Disziplin und Grad erledigt. Der Rest ist jetzt Fund 7.
- Fund 10, die Bestandsliste: Der Abgleich zwischen Geräten ist aufgeteilt und steht nicht mehr in der Liste (#177). Der Rest ist jetzt Fund 8 und Fund 9.

Vom Eigentümer abgelehnt: keiner, soweit das Repo es zeigt. Offen ist seine Entscheidung zu den Diagrammen von Shinki (Fund 9).

Für dieses Audit wurde der Code gelesen und die Strukturprüfung ausgeführt; sie meldet keinen Verstoß. Die Tests liefen dabei nicht; die Angaben zum Risiko stützen sich darauf, dass es sie gibt.
