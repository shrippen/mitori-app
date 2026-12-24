# Changelog

## [Unreleased]

## [0.4.2] — 2026-12-22

### English

Mitori says when a newer version is out, the glossary speaks in the Flatpak too, and one device no longer stops the sync of all others. Pages line up, changes fade in, and the keyboard needs fewer steps.

#### New
- The start menu says when a newer Mitori is out, with the way to the release page. "Not now" hides the hint until the next version. Mitori asks once a day and sends nothing about you; Settings → Appearance switches it off.
- Flatpak: the glossary speaks its words, as the other packages do, when speech-dispatcher with a Japanese voice runs on the computer.

#### Improved
- Sync: an address with http:// shows a warning, as the app password and the notes then go over the network unencrypted. An address without https:// or http:// gets https://.
- Start menu: with the keyboard, the arrow keys move from tile to tile, and the page follows the tile in focus. Before, only Tab did.
- Android: scanning a DVD's code uses the phone's camera directly. It needs less memory and lets go of the camera while Mitori is in the background.
- All pages: grades, headings and rows begin on one line, titles in lists stand below each other, and sections have the same room between them. Another grade, discipline, group or exam question fades in instead of snapping; with animations switched off it changes at once. Bold text keeps the style's own typeface.
- Rating boxes, empty dots, the rest of a progress bar and, in Shinki, a switch that is off have an edge that stands out (3:1 or more, before 1.3:1). The keyboard focus stands out in Breeze and Material too.
- Keyboard: the grades (and the filters of "All notes") are one stop of the Tab key, Left and Right go from one to the next. In the programme on a wide window F6 goes from the list to the player beside it and back; before it took up to 29 Tabs.
- The average of an exam round is written with one decimal everywhere: the statistics say "3.0", as the exam page does, not "3", and the axis of their chart is written the same way.

#### Fixed
- Video player: after you typed a note, erased it and moved on, your next note could land on the earlier technique. A word the keyboard had not finished yet now stays with its technique and is saved there. Undo (Ctrl+Z) no longer brings erased text back in the next technique's field.
- Sync: one device whose data on the server is damaged, or comes from a newer Mitori, stopped the sync on all devices. Now the data of the others still comes in; "Backup and sync" names the device and says what helps. Your own data waits until all can be read, so no note is lost that was changed on two devices.
- Sync: photos and voice notes of deleted notes stayed on the server for ever. Mitori now removes them there once they are 30 days old.
- Android: "Scan code" said at once that Mitori may not use the camera, without ever asking, while an app such as KDE Connect or a screen reader was reading the screen. Now Android asks. The same for a photo or a voice note with a note.
- Shinki: Enter opens the tile in focus, as Space does.
- Android: starting took several seconds (6.5 s on a Pixel 4), because Mitori looked for the Japanese voice through every language of the phone.
- Kante and Leinen: labels in capitals kept the small ß between them (“SCHLIEßEN”); now “SCHLIESSEN”.
- A technique is written the same in the lists of techniques, in the technique map and in the hits of the search: with a number its variant stands in the line below, and the attack reads "Attack (variant)". In some lists, and in the search's hits in notes, two techniques with different attacks looked alike before.
- "All notes", the technique map and the exam grade of a course: a tap on the chosen one no longer makes it look unchosen.
- A phone at twice the display size: no text or button runs past the edge any more. The disciplines become a drop-down there, fields and figures stand below each other, and previous and next show their icon only.
- Practice today: the line on how many techniques have no video on the device follows at once when videos finish loading or are removed while the page is open.
- Sync: a conflict in a note on a technique no longer in the programme showed its internal id; now it says "Technique no longer in the programme".
- A note that came by sync for a technique of a package this device never had said "Technique no longer in the programme"; now "Package not on this device".
- Closing the window during an exam round, or with techniques rated at its end, dropped the round without asking, and so did swiping the page away; now it asks first, as Back does.

All changes: https://github.com/shrippen/mitori-app/compare/v0.4.1...v0.4.2

### Deutsch

Mitori meldet, wenn es eine neuere Version gibt, das Glossar spricht auch im Flatpak, und ein Gerät hält den Abgleich der anderen nicht mehr auf. Die Seiten stehen auf einer Linie, Wechsel blenden ein, und die Tastatur braucht weniger Schritte.

#### Neu
- Das Startmenü meldet, wenn ein neueres Mitori da ist, mit dem Weg zur Release-Seite. „Jetzt nicht“ blendet den Hinweis bis zur nächsten Version aus. Mitori fragt einmal am Tag und sendet nichts über dich; unter Einstellungen → Darstellung lässt es sich abschalten.
- Flatpak: Das Glossar spricht seine Wörter vor, wie in den anderen Paketen, wenn auf dem Rechner speech-dispatcher mit einer japanischen Stimme läuft.

#### Verbessert
- Abgleich: Eine Adresse mit http:// zeigt eine Warnung, denn App-Passwort und Notizen gehen dann unverschlüsselt durchs Netz. Eine Adresse ohne https:// oder http:// bekommt https://.
- Startmenü: Mit der Tastatur führen die Pfeiltasten von Kachel zu Kachel, und die Seite rollt zur Kachel im Fokus. Vorher ging das nur mit Tab.
- Android: Das Scannen eines DVD-Codes nutzt die Kamera des Telefons direkt. Das braucht weniger Speicher und gibt die Kamera frei, solange Mitori im Hintergrund ist.
- Alle Seiten: Grade, Überschriften und Zeilen beginnen auf einer Linie, Titel in Listen stehen untereinander, und Abschnitte haben denselben Abstand. Ein anderer Grad, eine andere Sparte, Gruppe oder Prüfungsfrage blendet ein, statt umzuspringen; ohne Animationen wechselt sie sofort. Fetter Text behält die Schrift des Stils.
- Bewertungskästchen, leere Punkte, der Rest eines Fortschrittsbalkens und in Shinki ein ausgeschalteter Schalter haben einen Rand, der sich abhebt (mindestens 3:1, vorher 1,3:1). Auch in Breeze und Material hebt sich der Tastaturfokus ab.
- Tastatur: Die Grade (und die Filter von „Alle Notizen“) sind ein einziger Halt der Tab-Taste, die Pfeiltasten links und rechts gehen von einem zum nächsten. Im Programm auf einem breiten Fenster springt F6 von der Liste zum Player daneben und zurück; vorher brauchte es bis zu 29-mal Tab.
- Der Durchschnitt einer Prüfungsrunde steht überall mit einer Nachkommastelle: in der Statistik „3,0“ wie auf der Prüfungsseite, nicht „3“; die Achse ihres Diagramms ebenso.

#### Behoben
- Videoplayer: Wer eine Notiz tippte, wieder löschte und weiterging, fand die nächste Notiz womöglich bei der früheren Technik. Ein Wort, das die Tastatur noch nicht fertig hatte, bleibt jetzt bei seiner Technik und wird dort gespeichert. Rückgängig (Strg+Z) holt Gelöschtes nicht mehr in das Feld der nächsten Technik.
- Abgleich: Waren die Daten eines Geräts auf dem Server beschädigt oder kamen von einem neueren Mitori, glich keines der Geräte mehr ab. Jetzt kommen die Daten der anderen trotzdem an; „Sicherung und Abgleich“ nennt das Gerät und sagt, was hilft. Die eigenen Daten warten, bis alle lesbar sind, damit keine auf zwei Geräten geänderte Notiz verloren geht.
- Abgleich: Fotos und Sprachnotizen gelöschter Notizen blieben für immer auf dem Server. Mitori löscht sie dort jetzt, sobald sie 30 Tage alt sind.
- Android: „Code scannen“ meldete sofort, Mitori dürfe die Kamera nicht benutzen, ohne je zu fragen, solange eine App wie KDE Connect oder ein Bildschirmleser den Bildschirm mitliest. Jetzt fragt Android. Ebenso bei Foto und Sprachnotiz zu einer Notiz.
- Shinki: Enter öffnet die Kachel im Fokus, wie die Leertaste.
- Android: Der Start dauerte mehrere Sekunden (6,5 s auf einem Pixel 4), weil Mitori die japanische Stimme in allen Sprachen des Telefons suchte.
- Kante und Leinen: Beschriftungen in Großbuchstaben behielten ein kleines ß („SCHLIEßEN“); jetzt „SCHLIESSEN“.
- Eine Technik steht in den Listen der Techniken, auf der Technik-Landkarte und in den Treffern der Suche gleich da: Mit Nummer steht ihr Zusatz in der Zeile darunter, und der Angriff heißt „Angriff (Zusatz)“. In manchen Listen und bei Treffern in Notizen sahen vorher zwei Techniken mit verschiedenem Angriff gleich aus.
- „Alle Notizen“, Technik-Landkarte und Prüfungsgrad eines Lehrgangs: Ein Tipp auf das schon Gewählte lässt es nicht mehr abgewählt aussehen.
- Telefon bei doppelter Anzeigegröße: Kein Text und kein Knopf läuft mehr über den Rand. Die Sparten werden dort zur Auswahlliste, Felder und Zahlen stehen untereinander, und Zurück und Weiter zeigen nur ihr Symbol.
- Heute üben: Die Zeile, wie viele Techniken ohne Video auf dem Gerät sind, stimmt sofort, wenn Videos bei offener Seite fertig laden oder gelöscht werden.
- Abgleich: Ein Konflikt in einer Notiz zu einer Technik, die nicht mehr im Programm ist, zeigte deren interne Kennung; jetzt steht dort „Technik nicht mehr im Programm“.
- Eine per Abgleich gekommene Notiz zu einer Technik eines Lernpakets, das nie auf diesem Gerät war, hieß „Technik nicht mehr im Programm“; jetzt „Lernpaket nicht auf diesem Gerät“.
- Wer das Fenster während einer Prüfungsrunde oder mit eingeschätzten Techniken an ihrem Ende schloss, verlor die Runde ohne Nachfrage, ebenso beim Wegwischen der Seite; jetzt fragt Mitori zuerst, wie bei Zurück.

## [0.4.1] — 2026-11-14

### English

Screen readers can choose in the switches above the lists, and changing the style leaves no errors behind.

#### Improved
- Screen readers (TalkBack, Orca) can choose an option in the switches above the lists, such as the discipline in the programme, the statistics or the technique map. Before, in the styles Breeze, Material, Kante and Leinen, they could only read them out.

#### Fixed
- Changing the style (Settings → Appearance) could write errors to the log while the old window went: a page still sliding into place was moved one step further and touched pages already being removed.

All changes: https://github.com/shrippen/mitori-app/compare/v0.4.0...v0.4.1

### Deutsch

Screenreader können in den Umschaltern über den Listen wählen, und ein Wechsel des Stils hinterlässt keine Fehler mehr.

#### Verbessert
- Screenreader (TalkBack, Orca) können in den Umschaltern über den Listen eine Option wählen, etwa die Sparte im Programm, in der Statistik oder auf der Landkarte. Vorher konnten sie sie in den Stilen Breeze, Material, Kante und Leinen nur vorlesen.

#### Behoben
- Ein Wechsel des Stils (Einstellungen → Darstellung) konnte Fehler ins Protokoll schreiben, während das alte Fenster ging: Eine Seite, die noch an ihren Platz glitt, wurde einen Schritt weiter bewegt und berührte Seiten, die schon entfernt wurden.

## [0.4.0] — 2026-11-14

### English

Learning videos with techniques of their own, a new start menu of tiles and a dark player. On tablets and wide windows the pages, the glossary and the technique map use the width.

#### New
- Learning videos: a new start tile for video packages with techniques of their own, apart from the exam programme. A package loads with its own code (Settings → Videos), like the DVD videos; until then the app shows nothing of it. Its techniques are listed in sections; tap one for its description, how well it sits, notes and the video, or to jump to the same technique in the exam programme, and back from the exam technique to the learning videos that teach it. On a tablet the packages and the open one stand side by side.
- Videos: the list is grouped into exam videos and unlocked learning videos. A package that needs a newer Mitori says so instead of offering to load.
- All notes: a filter for notes on learning videos.
- Search: also finds words in the Shinki Toho comments (a hit opens the comment) and in your course notes (a hit opens the notebook at that entry).
- Player: subtitles, where a video brings them (learning videos), shown by default; a button turns them off or picks the language. The text grows with the picture; its size is set in Settings → Videos.
- Videos: choose where the loaded videos lie: on the device, on an SD card (Android) or in a folder of your own (Linux). A new place takes the videos along.
- Start menu: a new look with tiles of different sizes. The programme tile is always twice as wide and high as the others and shows the grade ladder, how well the techniques up to your practice grade sit and the technique to continue with; Today shows what is due with a button that starts the training; the exam tile counts down to a planned exam with the share of its techniques you know; statistics show the last 30 days and your streak; courses the next date; the technique map as a miniature; the glossary a word a day; and a new tile the latest note. The tiles fill in after the page is drawn, so the start stays fast.

#### Improved
- Tablets and wide windows: pages keep a width that reads, in the middle, instead of running across the screen; the start tiles fill a tablet's screen; the welcome's "Next" stands below its text.
- Small phones: long titles, the exam hint and the rating "exam-ready" show whole; the year calendar stands in two halves with its weekday names; the forms of My grades line up; the player's subtitle switch shares the row with sound and screen; a legend that wraps leaves no key alone on its last line; a notebook title longer than two lines ends in "…".
- Glossary: on a tablet sideways a letter rail, the list and a detail of the word tapped (kanji, reading, translation, pronunciation, techniques); on a phone a slim letter rail at the edge that you can drag over, with a bubble, and headings that stay at the top. The hints above the list are shorter.
- Programme on a phone held sideways: the discipline and the grades scroll away with the techniques, as on a tablet, so the list gets the screen's height.
- Lists: long names and their second line wrap instead of ending in "…" (Ô-dachi forms in the programme on a tablet, all styles as in Shinki).
- Technique map: on a tablet the map stands in the middle with the tapped technique beside it (rating, note, video), the place marked; above it its video plays small, silent and in a loop, where the video is on the device, with one button to pause; the filters stand compactly at the top (on a phone too).
- Start menu: the planned exam is no longer a hint box above the tiles; the exam tile shows it.
- Player: a new dark layout with a video. Sideways the picture fills the page, with the name and Notes at the top, the four ratings at the right edge and one plate at the foot (timeline, tempo, frames, loop, subtitles, sound, full screen, next). Upright the middle shows how the technique was rated over time and its last notes, with a field for today's, and the controls, ratings and the way on lie in reach of the thumb.

#### Fixed
- Videos: a failed update of the videos no longer loses the ones already loaded; they stay until the new ones are in place. A download waiting for Wi-Fi now starts by itself when Wi-Fi or a cable comes.
- Kante style: disabled buttons and fields on the pages showed the platform's colours instead of Kante's.
- Player: the Back key (Android, Alt+Left) left the player playing unseen in the background; it now leaves it, as Escape does.
- Desktop: Escape goes back one page on every page, not only in the player. In a field with text it first leaves the field, so the text stays.
- Android: at start and after a change of style the interface was seen building up; it now shows once it stands.
- Kante and Leinen: the title bar showed the platform's colours (on Android a pale white).

#### Note
- Videos: the "Video folder" setting for video files of one's own is gone. Such files rarely fit the cut points of the techniques; the videos come with the DVD codes.

All changes: https://github.com/shrippen/mitori-app/compare/v0.3.0...v0.4.0

### Deutsch

Lernvideos mit eigenen Techniken, ein neues Startmenü aus Kacheln und ein dunkler Player. Auf Tablets und in breiten Fenstern nutzen die Seiten, das Glossar und die Landkarte die Breite.

#### Neu
- Lernvideos: eine neue Kachel im Startmenü für Videopakete mit eigenen Techniken, getrennt vom Prüfungsprogramm. Ein Paket wird mit einem eigenen Code geladen (Einstellungen → Videos), wie die Videos der DVDs; bis dahin zeigt die App nichts davon. Seine Techniken stehen in Abschnitten; Antippen zeigt Beschreibung, Stand, Notizen und Video oder springt zur selben Technik im Prüfungsprogramm, und von der Prüfungstechnik zurück zu den Lernvideos, die sie zeigen. Auf einem Tablet stehen die Pakete und das geöffnete Paket nebeneinander.
- Videos: Die Liste ist nach Prüfungsvideos und freigeschalteten Lernvideos gegliedert. Ein Paket, das ein neueres Mitori braucht, sagt das, statt zum Laden anzubieten.
- Alle Notizen: ein Filter für Notizen zu Lernvideos.
- Suche: findet auch Wörter in den Shinki-Toho-Kommentaren (ein Treffer öffnet den Kommentar) und in deinen Lehrgangsnotizen (ein Treffer öffnet das Notizbuch an dieser Notiz).
- Player: Untertitel, wo ein Video welche mitbringt (Lernvideos), standardmäßig an; ein Knopf schaltet sie aus oder wählt die Sprache. Die Schrift wächst mit dem Bild; ihre Größe steht in Einstellungen → Videos.
- Videos: Wähle, wo die geladenen Videos liegen: auf dem Gerät, auf einer SD-Karte (Android) oder in einem eigenen Ordner (Linux). Ein neuer Ort nimmt die Videos mit.
- Startmenü: ein neues Aussehen mit Kacheln unterschiedlicher Größe. Die Programmkachel ist immer doppelt so breit und hoch wie die anderen und zeigt die Gradleiter, wie sicher die Techniken bis zu deinem Übungsgrad sitzen und die Technik zum Weitermachen; Heute zeigt, was fällig ist, mit einem Knopf, der das Training startet; die Prüfungskachel zählt bis zur geplanten Prüfung herunter, mit dem Anteil der Techniken, die du sicher kannst; die Statistik zeigt die letzten 30 Tage und deine Serie; die Lehrgänge den nächsten Termin; die Landkarte als Miniatur; das Glossar ein Wort am Tag; und eine neue Kachel die letzte Notiz. Die Kacheln füllen sich, nachdem die Seite steht, damit der Start schnell bleibt.

#### Verbessert
- Tablets und breite Fenster: Seiten behalten eine lesbare Breite in der Mitte, statt über den ganzen Bildschirm zu laufen; die Kacheln der Startseite füllen ein Tablet; „Weiter“ in der Einführung steht unter dem Text.
- Kleine Telefone: lange Titel, der Prüfungshinweis und die Einschätzung „prüfungsreif“ stehen ganz da; der Jahreskalender steht in zwei Hälften mit seinen Wochentagen; die Felder in Meine Grade fluchten; der Untertitel-Schalter im Player steht in der Zeile mit Ton und Bildschirm; eine umbrechende Legende lässt keinen Eintrag allein in der letzten Zeile; ein Notizbuchtitel über zwei Zeilen endet mit „…“.
- Glossar: auf einem Tablet quer eine Buchstabenleiste, die Liste und ein Detail zum angetippten Wort (Kanji, Lesung, Übersetzung, Aussprache, Techniken); auf dem Handy eine schmale Buchstabenleiste am Rand, über die man ziehen kann, mit Blase, und Überschriften, die oben stehen bleiben. Die Hinweise über der Liste sind kürzer.
- Programm am quer gehaltenen Telefon: Sparte und Grade scrollen mit den Techniken weg, wie auf dem Tablet; die Liste bekommt die Höhe des Bildschirms.
- Listen: Lange Namen und ihre zweite Zeile brechen um, statt mit „…“ zu enden (Ô-dachi-Formen im Programm auf dem Tablet, alle Stile wie Shinki).
- Landkarte: Auf einem Tablet steht die Karte in der Mitte, daneben die angetippte Technik mit Stand, Notiz und Video, der Ort ist markiert; darüber läuft ihr Video klein, stumm und in Schleife, wenn es auf dem Gerät ist, mit einer Taste zum Anhalten; die Filter stehen kompakt oben (auch auf dem Telefon).
- Startmenü: die geplante Prüfung steht nicht mehr als Hinweis über den Kacheln, die Prüfungskachel zeigt sie.
- Player: neues dunkles Layout mit Video. Quer füllt das Bild die Seite; oben stehen der Name und „Notizen“, am rechten Rand die vier Einschätzungen, unten eine Leiste (Zeitleiste, Tempo, Einzelbilder, Schleife, Untertitel, Ton, Vollbild, weiter). Hochkant zeigt die Mitte, wie die Technik eingeschätzt wurde, und die letzten Notizen mit einem Feld für die heutige; Steuerung, Einschätzung und Weiter liegen in Daumenreichweite.

#### Behoben
- Videos: Ein gescheitertes Update der Videos verliert die schon geladenen nicht mehr; sie bleiben, bis die neuen bereitliegen. Ein Download, der auf WLAN wartet, startet jetzt von selbst, sobald WLAN oder ein Kabel da ist.
- Stil Kante: deaktivierte Knöpfe und Felder auf den Seiten zeigten die Farben der Plattform statt die von Kante.
- Player: Die Zurück-Taste (Android, Alt+Links) ließ den Player unsichtbar im Hintergrund weiterspielen; jetzt verlässt sie ihn wie Escape.
- Desktop: Escape geht auf jeder Seite eine Seite zurück, nicht nur im Player. In einem Feld mit Text verlässt es zuerst das Feld, der Text bleibt.
- Android: Beim Start und nach einem Wechsel des Stils sah man die Oberfläche sich aufbauen; jetzt erscheint sie, wenn sie steht.
- Kante und Leinen: Die Titelleiste zeigte die Farben der Plattform (unter Android ein blasses Weiß).

#### Hinweis
- Videos: Die Einstellung „Videoordner“ für eigene Videodateien entfällt. Solche Dateien passen selten zu den Stellen der Techniken; die Videos kommen mit den Codes der DVDs.

## [0.3.0] — 2026-11-10

### English

Mitori on Android now has the same id as on Linux, `io.github.shrippen.Mitori`. It installs as a new app; move your data over as described below.

#### Note
- Android: the app has a new id, `io.github.shrippen.Mitori`, the same as on Linux. It installs as a new app next to the old one (`com.github.shrippen.mitori`); nothing carries over by itself. Before uninstalling the old app, save a backup (Settings → Backup and sync) and restore it in the new app: it holds ratings, notes, exam rounds, notebooks, grades, photos and voice notes. Videos, DVD codes and settings are not in it: keep your DVD codes at hand, unlock the videos again with them, set the settings again and sign in to sync again.

All changes: https://github.com/shrippen/mitori-app/compare/v0.2.0...v0.3.0

### Deutsch

Mitori hat unter Android jetzt dieselbe Kennung wie unter Linux, `io.github.shrippen.Mitori`, und wird als neue App installiert; die Daten wie unten beschrieben umziehen.

#### Hinweis
- Android: Die App hat eine neue Kennung, `io.github.shrippen.Mitori`, dieselbe wie unter Linux. Sie wird als neue App neben der alten (`com.github.shrippen.mitori`) installiert; von selbst wird nichts übernommen. Vor dem Deinstallieren der alten App eine Sicherung speichern (Einstellungen → Sicherung und Abgleich) und in der neuen App einlesen: Sie enthält Einschätzungen, Notizen, Prüfungsrunden, Lehrgänge, Noten, Fotos und Sprachnotizen. Videos, DVD-Codes und Einstellungen sind nicht darin: die DVD-Codes bereithalten, die Videos damit neu freischalten, die Einstellungen neu setzen und für den Abgleich neu anmelden.

## [0.2.0] — 2026-11-09

### English

A faster Mitori: it starts sooner, saving a rating or a note no longer makes you wait, and on Linux the calendar pages open in about half the time.

#### Improved
- Saving a rating, a note or a course entry no longer waits for the storage to confirm each write. Every tap held the app for about 30 ms before, longer on a phone.
- Mitori starts faster after years of use: reading the practice history took a third of the start with five years of ratings, now about a tenth.
- Linux: All years, Statistics and All notes open up to twice as fast. Working out the local day for each date no longer reads the system's time zone file every time.

#### Note
- Linux: if the time zone changes while Mitori runs, it counts after a restart.
- A power cut may lose the last saves; Mitori closing or crashing does not. If Mitori or the device stops while a backup replaces its data (Backup and sync, “Replace …”), replace it again.

All changes: https://github.com/shrippen/mitori-app/compare/v0.1.1...v0.2.0

### Deutsch

Ein schnelleres Mitori: Es startet früher, das Speichern einer Einschätzung oder Notiz lässt nicht mehr warten, und unter Linux öffnen die Kalenderseiten in etwa der halben Zeit.

#### Verbessert
- Das Speichern einer Einschätzung, Notiz oder eines Lehrgangseintrags wartet nicht mehr darauf, dass der Speicher jeden Schreibvorgang bestätigt. Jeder Tipp hielt die App vorher etwa 30 ms auf, auf einem Telefon länger.
- Mitori startet nach Jahren der Nutzung schneller: Das Lesen des Übungsverlaufs brauchte mit fünf Jahren Einschätzungen ein Drittel des Starts, jetzt etwa ein Zehntel.
- Linux: „Alle Jahre“, Statistik und „Alle Notizen“ öffnen bis zu doppelt so schnell. Der Tag in Ortszeit wird nicht mehr für jedes Datum aus der Zeitzonendatei des Systems gelesen.

#### Hinweis
- Linux: Ändert sich die Zeitzone, während Mitori läuft, gilt sie nach einem Neustart.
- Ein Stromausfall kann die letzten Speichervorgänge verlieren, ein Schließen oder Absturz von Mitori nicht. Hält Mitori oder das Gerät an, während eine Sicherung die Daten ersetzt (Sicherung und Abgleich, „Ersetzen …“), noch einmal ersetzen.

## [0.1.1] — 2026-11-08

### English

A fix for Android: the app now reaches the internet, so the DVD code loads the exam videos. With it come a faster Practise today and a few fixes.

#### Improved
- Practise today opens faster: the page shows at once, the due techniques follow a moment later. After years of use it took noticeably long before.

#### Fixed
- Android: the app could not open any secure (HTTPS) connection, because a library for it was missing from the APK. The video list stayed empty, a DVD code could not be unlocked and the course calendar did not load. All three work now.
- Glossary: after a tap on a letter the list now stays there; it sometimes jumped back to the top, for example after turning the phone.
- Closing the window during a voice recording no longer loses it: it is kept with the note's text.

#### Note
- About Mitori now also lists the licences of OpenSSL and the OpenMP runtime, which the APK contains.

All changes: https://github.com/shrippen/mitori-app/compare/v0.1.0...v0.1.1

### Deutsch

Eine Korrektur für Android: Die App kommt jetzt ins Internet, der Code der DVD lädt die Prüfungsvideos. Dazu kommen ein schnelleres „Heute üben“ und ein paar Korrekturen.

#### Verbessert
- „Heute üben“ öffnet schneller: Die Seite steht sofort, die fälligen Techniken folgen einen Augenblick später. Nach Jahren der Nutzung dauerte es vorher spürbar.

#### Behoben
- Android: Die App konnte keine sichere Verbindung (HTTPS) aufbauen, weil eine Bibliothek dafür im APK fehlte. Die Videoliste blieb leer, der Code einer DVD ließ sich nicht freischalten, und der Lehrgangskalender lud nicht. Alle drei gehen jetzt.
- Glossar: Nach dem Tippen auf einen Buchstaben bleibt die Liste dort; vorher sprang sie manchmal nach oben zurück, etwa nach dem Drehen des Telefons.
- Wer das Fenster während einer Sprachaufnahme schließt, verliert sie nicht mehr: Sie bleibt mit dem Text der Notiz erhalten.

#### Hinweis
- „Über Mitori“ nennt jetzt auch die Lizenzen von OpenSSL und der OpenMP-Laufzeit, die das APK enthält.

## [0.1.0] — 2026-11-07

### English

The first release: Mitori puts the exam programmes of Aikido Shinki Rengo, Daitoryu and Itto-den Shinki Toho on your phone, tablet or desktop, so you can look up every technique, practise it, rate how well you know it and prepare for your next exam.

#### New
- The programmes of all three disciplines, grade by grade, with Japanese names and kanji, the attacks and groups as in the exam rules, and the comments on Shinki Toho; in German or English.
- Tap a technique and its place in the exam video plays: slow motion in three speeds, loop, frame by frame, full screen; swipe for brightness and volume.
- Rate each technique from 1 (seen) to 4 (ready for the exam); the programme and the grade chips show where you stand.
- Practise today: what is due by a review plan up to your practice grade, as a training playlist where rating moves on to the next technique.
- Notes on every technique, with photos and voice notes; all notes in one list, filtered by discipline and courses; search across techniques and your notes.
- Exam mode: a mock exam as a board, all or 8, 12 or 15 techniques of a grade, in order or shuffled, with a few from earlier grades; at the end you rate each one and the round goes into your statistics.
- Technique map: attack × technique for all grades up to yours, each place in the colour of how well you know it.
- Glossary with the Aiki-Budo lexicon, kanji, translation and pronunciation (where the device has a Japanese voice).
- Statistics: practice days as a calendar, techniques practised, the state of each grade and the average of your mock exams; all years at a glance.
- Courses from the association's course calendar, one notebook per course (with photos, voice notes and linked techniques, export as ZIP), add a course to your device calendar; your own courses too.
- My grades: the grades you passed, the next one with its waiting time, an exam planned on a course; the start menu, Practise today and the exam mode show it.
- Exam videos from the DVDs: the DVD's code (typed or scanned as QR code) loads its videos onto the device, checked and decrypted there.
- Backup to a file (merge or replace when reading it back) and sync between your devices over WebDAV or Nextcloud, with a choice when the same note was changed on two devices.
- Two styles of its own, Kante and Shinki (after the club's newspaper), next to Breeze and Material; style and language change without a restart.
- Phone, tablet (list and page side by side) and desktop: an APK for Android, an AppImage and Flatpaks for Linux and Plasma Mobile.

#### Note
- The videos are not part of the app: they come from the DVDs of the Shinkiryu association, and each DVD's code unlocks its own. Without a code the app shows the programme, notes and everything else, only no video.
- Videos load over Wi-Fi only unless you allow otherwise; they need space on the device.
- Not yet tested on a real phone: scanning the QR code, the camera and microphone for notes, keeping the screen on while practising. Sync is not yet tested against a real Nextcloud. Please report what fails.
- The APK needs Android 9 or newer on a 64-bit ARM phone. The AppImage is for x86_64; the Flatpaks are for x86_64 and aarch64 (Plasma Mobile). The Flatpak has no pronunciation in the glossary yet.
- App stores (F-Droid, Flathub) come later; until then updates come as new files on the release page.

All changes: https://github.com/shrippen/mitori-app/commits/v0.1.0

### Deutsch

Das erste Release: Mitori bringt die Prüfungsprogramme von Aikido Shinki Rengo, Daitoryu und Itto-den Shinki Toho auf Telefon, Tablet oder Desktop, damit du jede Technik nachschlagen, üben, einschätzen und dich auf deine nächste Prüfung vorbereiten kannst.

#### Neu
- Die Programme aller drei Sparten, Grad für Grad, mit japanischen Namen und Kanji, Angriffen und Gruppen wie in der Prüfungsordnung und den Kommentaren zu Shinki Toho; auf Deutsch oder Englisch.
- Technik antippen, ihre Stelle im Prüfungsvideo läuft: Zeitlupe in drei Stufen, Schleife, Einzelbild, Vollbild; Wischen für Helligkeit und Lautstärke.
- Jede Technik einschätzen von 1 (gesehen) bis 4 (prüfungsreif); Programm und Grad-Chips zeigen deinen Stand.
- Heute üben: was nach Plan fällig ist, bis zu deinem Übungsgrad, als Training in einer Playliste, in der Einschätzen zur nächsten Technik weiterschaltet.
- Notizen zu jeder Technik, mit Fotos und Sprachnotizen; alle Notizen in einer Liste, gefiltert nach Sparte und Lehrgängen; Suche über Techniken und deine Notizen.
- Prüfungsmodus: eine Probeprüfung als Tafel, alle oder 8, 12 oder 15 Techniken eines Grades, in Reihenfolge oder gemischt, mit Stichproben aus früheren Graden; am Ende schätzt du jede ein, die Runde geht in die Statistik.
- Technik-Landkarte: Angriff × Technik über alle Grade bis zu deinem, jeder Platz in der Farbe deines Stands.
- Glossar mit dem Aiki-Budo-Lexikon, Kanji, Übersetzung und Aussprache (wo das Gerät eine japanische Stimme hat).
- Statistik: Übungstage als Kalender, geübte Techniken, Stand je Grad und der Schnitt deiner Probeprüfungen; alle Jahre auf einen Blick.
- Lehrgänge aus dem Lehrgangskalender des Verbands, je Lehrgang ein Notizbuch (mit Fotos, Sprachnotizen und verknüpften Techniken, Export als ZIP), Lehrgang in den Gerätekalender eintragen; auch eigene Lehrgänge.
- Meine Grade: abgelegte Grade, der nächste mit Wartezeit, eine auf einem Lehrgang vorgemerkte Prüfung; Startmenü, Heute üben und Prüfungsmodus zeigen sie.
- Prüfungsvideos der DVDs: der Code der DVD (getippt oder als QR-Code gescannt) lädt ihre Videos aufs Gerät, dort geprüft und entschlüsselt.
- Sicherung als Datei (beim Einlesen zusammenführen oder ersetzen) und Abgleich zwischen deinen Geräten über WebDAV oder Nextcloud, mit einer Wahl, wenn dieselbe Notiz auf zwei Geräten geändert wurde.
- Zwei eigene Stile, Kante und Shinki (nach der Vereinszeitung), neben Breeze und Material; Stil und Sprache wechseln ohne Neustart.
- Telefon, Tablet (Liste und Seite nebeneinander) und Desktop: eine APK für Android, ein AppImage und Flatpaks für Linux und Plasma Mobile.

#### Hinweis
- Die Videos gehören nicht zur App: sie kommen von den DVDs des Shinkiryu-Verbands, und der Code jeder DVD schaltet ihre frei. Ohne Code zeigt die App Programm, Notizen und alles andere, nur kein Video.
- Videos laden nur im WLAN, wenn du es nicht anders erlaubst; sie brauchen Platz auf dem Gerät.
- Noch nicht auf einem echten Telefon getestet: QR-Code scannen, Kamera und Mikrofon für Notizen, Bildschirm an beim Üben. Der Abgleich ist noch nicht gegen eine echte Nextcloud getestet. Bitte melde, was nicht geht.
- Die APK braucht Android 9 oder neuer auf einem Telefon mit 64-Bit-ARM. Das AppImage ist für x86_64, die Flatpaks für x86_64 und aarch64 (Plasma Mobile). Im Flatpak fehlt die Aussprache im Glossar noch.
- App-Stores (F-Droid, Flathub) kommen später; bis dahin kommen Updates als neue Dateien auf der Release-Seite.

[Alle Änderungen](https://github.com/shrippen/mitori-app/commits/v0.1.0)
