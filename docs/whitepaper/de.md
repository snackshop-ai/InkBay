# INKBAY — Whitepaper

**Version 2.0 — Dezember 2026**

**Maßgebliches Dokument:** Englisch (`en`). Die übrigen elf festen Sprachen sind vollständige Übersetzungen dieses Textes. Weichen eine Übersetzung und dieses Dokument voneinander ab, gilt dieses Dokument.

**Geltungsbereich:** das Produkt, die Währung, das Treuhand- und Prüfsystem, das Sprachsystem und die Betriebsregeln von INKBAY.

**Was sich seit v1.0 geändert hat:** Diese Ausgabe entspricht dem ausgelieferten Client. Die wichtigsten Änderungen sind die Zensus-Schwelle und die Warteschlange ausstehender Meldungen im Meldezentrum pro Sprache, der blinde Rat mit 24-Stunden-Schichten, der vierte Meldegrund `Other (self-written)`, der Meldeablauf für Übersetzungen, die Bewertungssitzung zur Verpflichtung (200 INK Basis, 2 INK je Prüfung, 10 Tage), das 72-Stunden-Einspruchsfenster und die einsprachigen Moderatorzertifikate.

---

## 0. Zusammenfassung

INKBAY ist eine Lese- und Schreibplattform für lange Fiktion, aufgebaut auf genau zwei Inhaltsformaten: `NOVEL` (Textfiktion) und `COMIC` (illustrierte Fiktion). Es gibt keinerlei Audioebene. Keine Erzählstimme, keine Sprachausgabe, keinen Audio-Upload-Pfad, keinen Audioplayer und keinen Anhören-Knopf. Der Inhaltsvertrag umfasst ausschließlich Text und sequenzielle Kunst.

INKBAY wird in Pi bezahlt und führt seine Bücher in INK zu einem festen Kurs von **100 INK = 1 Pi**. INK ist kein Plattform-Token und wird niemals verschenkt. Es entsteht nur, wenn Pi eingezahlt wird (1 Pi wird zu 100 INK), und vergeht nur, wenn INK abgehoben wird (100 INK werden zu 1 Pi, abzüglich 0.01 Pi Netzwerkgebühr). Es gibt keine Airdrops, keine Willkommensboni, kein Mining, keine Staking-Rendite und keine Belohnungsausgabe. Jede Rückerstattung, jeder Preis, jede Treuhandfreigabe und jede Moderationsaufteilung wird aus INK gezahlt, das bereits im Hauptbuch existiert.

Die Erlösregel ist öffentlich und fest: **90% jeder bezahlten Kapitel-Freischaltung gehen an die Urheberseite, 9% an den Plattformbetrieb und 1% an das Einladungsprogramm.** Die Bruttogebühr der Plattform beträgt 10%, und die 1% Einladungsprovision wird aus dieser Gebühr entnommen statt daraufgesetzt. Gehört das Kapitel zu einer Übersetzung, teilen Autor und Übersetzer die 90% der Urheberseite nach der Aufteilung, die der Autor in der Ausschreibung veröffentlicht hat — Übersetzeranteil von 10% bis 80% in 1-Punkt-Schritten, der Autor erhält den Rest. Die 10% der Plattform ändern sich nie.

Vertrauen wird mit Geld abgesichert, nicht mit Versprechen. Das Veröffentlichen einer Geschichte sperrt **1,000 INK Treuhand für 90 Tage**. Die Bewerbung als Übersetzer sperrt eine Kaution von **200 INK**, die zugleich den Bewertungspool des Kandidaten speist. Eine Lesermeldung gegen ein Originalwerk sperrt **20 INK**. Eine Moderatorstimme sperrt **5 INK**. Eine Gutachterstimme in einer Bewertungssitzung sperrt **2 INK**. Ein Einspruch sperrt **100 INK**. Ein bestätigter Verstoß verwirkt die Geschichtentreuhand und teilt den entstandenen Pool **zu 20% an zutreffende Melder und zu 80% an zutreffende Prüfer**; jeder Leser, der für das betroffene Werk bezahlt hat, erhält eine vollständige Rückerstattung. Freischaltungserlöse bleiben **90 Tage** gesperrt — genau das Fenster, in dem ein Verstoß gefunden und das Geld zurückgeholt werden kann.

Moderationskapazität ist eine Schwelle, keine Annahme. Das Meldezentrum einer Sprache öffnet erst, wenn für diese Sprache **mindestens 20 ACTIVE einsprachige Moderatorzertifikate** existieren. Bis dahin warten gültige Meldungen in einer **Warteschlange** — es wird keine Kaution erhoben, das Werk bleibt vollständig sichtbar, und es gibt keine Höchstwartezeit; die Warteschlange aktiviert sich in dem Moment, in dem der Zensus erreicht ist. Geöffnete Fälle entscheidet ein **blinder Rat**, dessen Sitze nach Rangstufe gezogen werden und dessen jeder Sitz innerhalb einer **24-Stunden-Schicht** abstimmt.

Drei Sprachebenen werden strikt getrennt. **Ebene 1** ist die Oberflächensprache, im Profil sofort zwischen zwölf festen Sprachen umschaltbar. **Ebene 2** ist die Zertifizierung: Muttersprachzertifikate, Übersetzerzertifikate pro geordnetem Sprachpaar, Gutachterzertifikate und einsprachige Moderatorzertifikate. **Ebene 3** ist die Werksprache: die vom Autor erklärte Originalsprache und die Zielsprache jeder Übersetzung. Das Ändern einer Ebene ändert nie die anderen.

Qualität entsteht durch Menschen, die ihre Sprachfähigkeit nachgewiesen haben und die Geld riskieren. Übersetzer bestehen ein richtungsgebundenes Zertifikat und legen danach eine bezahlte, anonyme Zehn-Tage-Bewertungssitzung ab. Gutachter bestehen ein Muttersprachzertifikat, bevor sie die Gutachterprüfung ablegen dürfen. Moderatoren bestehen eine Prüfung mit zwölf Fragen, halten ein Zertifikat in genau einer Sprache und werden nach der Treffsicherheit und Pünktlichkeit ihrer vergangenen Schichten eingestuft. Autoren können ihr eigenes Werk weder moderieren noch begutachten noch darauf staken, und vertraglich gebundene Übersetzer eines Werks können es ebenfalls weder moderieren noch darauf staken.

INKBAY erscheint zuerst als vollständiger Godot-Client, der den gesamten Regelsatz auf simulierten Guthaben demonstriert, und danach als gehosteter Dienst mit echtem Pi-Abwicklungsgateway, doppeltem Hauptbuch und auditierter Moderation. Dieses Whitepaper beschreibt beides: Die Regeln sind identisch, nur die Verwahrung des Pi ändert sich.

---

## 1. Gestaltungsprinzipien

Acht Regeln begrenzen jede Produktentscheidung. Sie stehen hier, weil jeder spätere Abschnitt eine Folge von ihnen ist.

1. **Zwei Formate, kein Audio.** Es existieren nur `NOVEL` und `COMIC`. Jede Nutzlast mit Audio-Schlüsseln wird vom Inhaltsvalidator abgelehnt. Audio ist keine deaktivierte Funktion; es liegt außerhalb des Produkts.
2. **Eine Bindung, eine Ausgaberichtung.** 100 INK ist immer 1 Pi. INK wird nur gegen eine bestätigte Pi-Einzahlung ausgegeben und nur bei einer Auszahlung verbrannt. Es gibt keinen zweiten Ausgabeweg.
3. **Keine erfundenen Belohnungen.** Aktionen, Zertifikate, Prüfungen, Empfehlungen, Staking und Moderation erzeugen niemals INK. Sie verteilen vorhandenes INK um, oder sie zahlen nichts.
4. **Geld ist ein Hauptbuch, keine Spalte.** Jede Guthabenänderung ist eine ausgeglichene Doppelbuchungs-Transaktion mit einem Idempotenzschlüssel. Kein Code-Pfad führt `balance = balance + x` aus.
5. **Vertrauen kostet eine Kaution.** Alles, was einem anderen Teilnehmer schaden kann — Veröffentlichen, Übersetzen, Melden, Abstimmen, Einspruch — erfordert eine erstattbare oder verwirkbare Kaution. Prüfungen, die nichts kosten, werden nicht geprüft.
6. **Menschen entscheiden, Geld filtert, Kapazität begrenzt.** Die Automatisierung bereitet Fälle vor, anonymisiert Identitäten und erzwingt Fristen; ein Fall wird nie eröffnet, ohne dass genug zertifizierte Moderatoren zu seiner Entscheidung bereitstehen; Menschen mit zertifizierter Sprachfähigkeit und eigenem Risiko entscheiden die Ergebnisse.
7. **Sprachen sind getrennte Zustände.** Oberflächensprache, Zertifizierungssprache und Werksprache sind drei verschiedene Dinge und werden nie in einer Einstellung zusammengefasst.
8. **Veröffentlichte Konstanten.** Jeder Satz, jede Kaution, jede Frist und jeder Schwellenwert in diesem Dokument ist eine Produktkonstante, sichtbar in der Oberfläche, wo er gilt. Eine Änderung ist ein versionspflichtiges Governance-Ereignis, keine stille Abstimmung.

---

## 2. Produktüberblick

INKBAY kennt fünf Arten von Teilnehmern, und ein Konto kann mehrere Rollen halten.

- **Leser** entdecken Werke, lesen kostenlose Kapitel, schalten bezahlte Kapitel mit INK frei, geben Autoren Trinkgeld, folgen Geschichten, melden Originalwerke (20 INK Kaution) und markieren Übersetzungen wegen Qualität (ohne Kaution), und sie staken INK auf Werke, an die sie glauben.
- **Autoren** veröffentlichen `NOVEL`- oder `COMIC`-Werke, setzen einen Freischaltungspreis pro Kapitel, halten 1,000 INK Treuhand pro Werk, stellen Übersetzer ein, verwalten die Übersetzungen ihres eigenen Werks und können einen bestätigten Verstoß einmal pro Fall anfechten.
- **Übersetzer** halten ein richtungsgebundenes Übersetzerzertifikat, bewerben sich auf Ausschreibungen mit einer Kaution von 200 INK, nehmen an anonymen Bewertungssitzungen teil, unterschreiben einen Auftragsvertrag und liefern übersetzte Kapitel. Ein Übersetzer kann auch wegen Übersetzungsqualität gemeldet werden und hat dann ein 72-Stunden-Fenster, um den Befund anzunehmen oder anzufechten.
- **Gutachter** halten ein Muttersprachzertifikat plus ein Gutachterzertifikat und bewerten Übersetzungskandidaten in anonymen 10-Tage-Sitzungen mit einer Kaution von 2 INK je Prüfung.
- **Moderatoren** halten ein einsprachiges Moderatorzertifikat, stimmen in blinden Räten mit 5 INK Einsatz pro Fall ab, arbeiten 24-Stunden-Schichten und werden nach der Treffsicherheit und Pünktlichkeit ihrer Entscheidungsgeschichte befördert oder degradiert.

Der Kernkreislauf ist: Ein Autor veröffentlicht ein Werk und sperrt 1,000 INK; Leser lesen kostenlose Kapitel und schalten bezahlte frei; Freischaltungserlöse bleiben 90 Tage gesperrt und werden dann an die Urheberseite freigegeben; ein Übersetzer kann für eine weitere Sprache verpflichtet werden, und Leser dieser Sprache schalten die übersetzte Ausgabe nach denselben Regeln frei; Meldungen, Einsprüche und Qualitätsprüfungen können den Kreislauf jederzeit unterbrechen, und Geld bewegt sich nur auf den in diesem Dokument beschriebenen Wegen.

Nichts in INKBAY ist in einer zweiten Währung bepreist. Es gibt keine Premium-Währung, keine Punkte, keine Edelsteine, kein separates Urheber-Guthaben. Eine Recheneinheit, eine Bindung.

---

## 3. Produktarchitektur

### 3.1 Inhaltsmodell

Ein **Werk** ist das Objekt oberster Ebene. Es trägt einen Titel, ein Cover im Verhältnis 2:3, ein Genre, ein Inhaltsformat (`NOVEL` oder `COMIC`), eine Originalsprache, eine Inhaltsangabe und einen Veröffentlichungszustand.

Unter dem Werk liegen die **Kapitel**. Ein `NOVEL`-Kapitel ist eine geordnete Menge Textblöcke; ein `COMIC`-Kapitel ist eine geordnete Menge Seitenbilder mit optionalen Texteinblendungen. Beide teilen dieselben kommerziellen Regeln: Ein Kapitel hat einen Freischaltungspreis in INK, wobei null kostenlos bedeutet, und ein Kapitel kann gesperrt, freigeschaltet oder zurückgezogen sein.

Eine **Übersetzung** ist ein abgeleitetes Werk. Sie verweist auf das Quellwerk, erklärt eine Zielsprache und besitzt ihre eigene Kapitelliste, ihre eigenen Freischaltungspreise und ihre eigenen Berechtigungen. Ein Leser, der die vietnamesische Ausgabe freigeschaltet hat, besitzt nicht die japanische Ausgabe; jede Ausgabe ist ein separater Kauf.

Berechtigungen sind die einzige Wahrheit für Leserechte. Es gibt kein „ist dieses Kapitel kostenlos"-Flag, das beim Lesen außer der Berechtigungsprüfung und dem Kapitelpreis consultiert wird. Der Inhalt selbst wird Seite für Seite über kurzlebige signierte Links ausgeliefert, die an das Konto und die Sitzung des Lesers gebunden sind, und jede Auslieferung wird für das forensische Wasserzeichnen protokolliert.

### 3.2 Leseerlebnis

Die Leseroberfläche ist in fünf Ziele gegliedert.

**Entdecken** zeigt das verfügbare Guthaben, eine Glocke mit Ungelesen-Badge, Suche, Format-Chips (`All`, `NOVEL`, `COMIC`), Genre-Chips, Sprach-Chips, einen `Top Stake`-Block und einen `Most Read`-Block. Werkskarten zeigen Titel, Autor, Sprache, Format, Preisspanne und Lesesignal. Die Glocke listet aktionsfähige Benachrichtigungen, markiert sie als gelesen und leitet jede auf den Bildschirm, zu dem sie gehört; einzelne Einträge können verworfen werden.

**Bibliothek** speichert gespeicherte Werke und das laufende Lesen, und hier werden Freischalt- und Stake-Bestätigungen angezeigt.

**Werkseite** präsentiert Cover, Inhaltsangabe, Kapitelliste, Freischaltungspreis pro Kapitel, Speichern/Folgen, `Apply as translator`, `Unlock`, `Stake`, `Report` und bei übersetzten Ausgaben `Report a translation problem`.

**Leser** präsentiert das Kapitel, die Kapitelnavigation und die Schriftgrößen-Regler `A−` und `A+` sowie eine einzige Aktionszeile unter der Kapitelnavigation: `Unlock now · x INK`, `Top up INK`, `Tip`, `Stake`, `Report` und `Highlight & report a translation error`. Kopierschutz und ein sitzungsbezogenes Wasserzeichen sind immer aktiv.

**Guthaben** ist in Abschnitt 3.7 beschrieben.

Kostenlose Kapitel sind ohne jedes Guthaben lesbar. Ein gesperrtes Kapitel zeigt seinen Preis und schaltet sich entweder sofort frei, wenn das Guthaben ausreicht, oder bietet eine Aufstockung an, wenn nicht. Lesefortschritt, Schriftgröße, Zeilenabstand, Hintergrund und Seitenmodus werden pro Konto gespeichert und über Geräte synchronisiert.

### 3.3 Autorenstudio

Das Autorenstudio hat vier Tabs: **Übersicht**, **Werke**, **Übersetzung** und **NFT**. Auf den Tabs gibt es keine numerischen Badges; Zähler leben in jedem Tab.

Das Anlegen eines Werks erfragt Format, Genre, ein Cover im Verhältnis 2:3, die Originalsprache, die Inhaltsangabe und den Inhalt und veröffentlicht mit einer einzigen Aktion: `Publish & lock 1,000 INK (90 days)`. Die Kaution wird vom verfügbaren Guthaben des Autors genommen; sie ist keine Gebühr und wird nach 90 stoßfreien Tagen vollständig zurückgegeben.

Die Bearbeitung eines Werks deckt Metadaten, Kapitelauswahl, Freischaltungspreis und die Originalsprache ab. Die Originalsprache ist nach der Veröffentlichung gesperrt, weil Zertifikate, Übersetzungen und Erlösaufteilungen alle an sie gekoppelt sind.

Das Kapitel schreiben unterstützt Entwürfe, die eine Navigation überleben, Wortzähler, geplante Veröffentlichung und Einreichung. Jedes Kapitel passiert den Inhaltsvalidator, der Audio-Schlüssel, leere Körper, fehlerhafte Comic-Seiten und verbotene Nutzlasten ablehnt.

Der Übersetzungs-Tab listet die von diesem Konto angelegten Ausschreibungen mit einem Filter pro Werk und zeigt die Kandidatenliste, den Bewertungsbericht und die beiden in Abschnitt 3.4 beschriebenen Vertragsaktionen.

### 3.4 Übersetzungsmarkt

Ein Autor öffnet eine Ausschreibung für eines seiner eigenen Werke. Die Ausschreibung erklärt das Werk, die aus dem Werk gelesene Quellensprache, die Zielsprache, den erwarteten Freischaltungspreis, das als Testkapitel genutzte Kapitel und die dem Übersetzer angebotene Erlösaufteilung in 1-Punkt-Schritten von 10% bis 80%. Die festen 10% der Plattform sind nicht Teil der Verhandlung.

Die Aufteilung kann bearbeitet werden, solange kein Übersetzer förmlich verpflichtet wurde. Sobald ein Übersetzer ausgewählt ist, ist die Aufteilung für diese Sprachausgabe gesperrt.

Ein Übersetzer bewirbt sich, indem er das Testkapitel zusammen mit einer **Kaution von 200 INK** einreicht. Die Teilnahmeberechtigung verlangt ein `ACTIVE` Übersetzerzertifikat für exakt dieses geordnete Paar, und der Autor des Werks kann sich nicht für seine Übersetzung bewerben. Bewerbungen warten **30 Tage** in einer Warteschlange; wer die Warteschlange verlässt oder sie auslaufen lässt, erhält die vollen 200 INK zurück. Ein Rückzug vor Öffnung einer Sitzung ist immer möglich.

Wenn der Autor eine Bewertungssitzung öffnet, werden die 200 INK des ausgewählten Kandidaten zur Basis des in Abschnitt 6.3 beschriebenen Sitzungs-Pools. Der Autor sieht pro Kandidat: den aggregierten Medianscore, die Konsensentscheidung (`Pass`, `Needs revision`, `Fail`), die Anzahl gültiger Prüfungen und das Ergebnis der Kandidatenprobe — **nicht** den Kommentarwortlaut der Gutachter in der Muttersprache, denn der Autor liest diese Sprache per Definition nicht. Der Autor wählt danach einen Übersetzer, der gegen die bereits gehaltenen 200 INK verpflichtet wird; bei der Auswahl wird kein zusätzlicher Betrag erhoben.

Die Auswahl eines Übersetzers verpflichtet genau die bereits gehaltenen 200 INK; der Autor zahlt bei der Auswahl nichts extra. Ein Kandidat, der länger als 30 Tage gewartet hat, hinterlässt eine Markierung am Werk, damit der Autor eine neue Ausschreibung öffnen kann.

Nach der Unterzeichnung kann der Autor einen Übersetzer **verwarnen**, was eine Notiz im Verantwortungs-Tab des Übersetzers hinterlässt, oder **den Vertrag beenden**. Wird ein zweiter Qualitätsbericht gegen dieselbe Übersetzung bestätigt, bleibt nur noch die Beendigung.

Das Öffnen einer Übersetzung für den Verkauf erfordert einen aktiven Vertrag mit veröffentlichter Aufteilung. Ein übersetztes Kapitel dessen Ausgabe keinen Vertrag und keine Aufteilung hat, wird mit dem Zustand `split_unset` von der Freischaltung blockiert. INKBAY erfindet niemals eine Standardaufteilung 60/30.

### 3.5 Bewertungszentrum (Verpflichtungsprüfung)

Das Bewertungszentrum bewertet Übersetzungskandidaten für Ausschreibungen. Der Zugriff verlangt ein Gutachterzertifikat für die gerade bewertete Sprache, das seinerseits ein aktives Muttersprachzertifikat für dieselbe Sprache verlangt.

Eine Sitzung läuft **10 Tage**. Die Identität des Kandidaten ist vor den Gutachtern vollständig verborgen. Jeder Gutachter zahlt **2 INK** bei, und jede eingereichte Prüfung muss alle vier Kriterien — **Treue, Natürlichkeit, Anrede & Ton, keine Maschinenübersetzung** — auf einer Skala von 1–5 bewerten, eine mit dem Sitzungs-Median konsistente Entscheidung treffen und einen Kommentar von mindestens 20 Zeichen tragen. Prüfungen, die weiter als 1.25 Punkte vom Konsens-Median entfernt sind, sind ungültig. Übersprungene, nachlässige (unauthentifiziert oder Vertrauensscore unter 70) oder unkooperative Prüfungen verwirken ihre 2 INK an den Pool.

Der Pool ist **200 INK (die Bewerbungskaution des Kandidaten) plus 2 INK je besetztem Gutachter**, und er wird an gültige, konsenskonforme Gutachter verteilt, gewichtet nach Gutachterstufe: Stufe 1 mit 1,000‰ und Stufe 2 mit 1,500‰. Stufe 2 verlangt einen Vertrauensscore von mindestens 90. Anteile werden auf Cents abgerundet; der Rest wird als Abgleichüberschuss (`RCN-RV-*`) verbucht. Geld wird nie gemünzt: Eine Sitzung ohne gültige Prüfungen gibt jede Kaution zurück und erstattet dem Kandidaten.

Die Entscheidung des Autors — verpflichten, überarbeiten oder ablehnen — wird aus dem Aggregatbericht getroffen; die einzelnen Kommentare bleiben im Zentrum.

### 3.6 Meldezentrum

Das Meldezentrum beherbergt zwei getrennte Abläufe: **Meldungen gegen Originalwerke** und **Meldungen gegen Übersetzungen**.

**Meldungen gegen Originalwerke.** Das Meldeformular bietet vier Grundgruppen aus der Herkunft des Werks. Jedes Werk kann wegen **Verstoß gegen die Inhaltsrichtlinien** gemeldet werden, und bei bestätigtem Fall finanziert die Treuhand des Autors den Belohnungspool. Werke, die als eigene Schöpfung auftreten, bieten **Urheberrecht / unbefugte Vervielfältigung**; Werke, deren angegebene Web2-Quelle gefälscht ist, bieten **gefälschte Quelle / Identitätsanmaßung**. Die vierte Option, **Sonstiges (selbst verfasst)**, verlangt vom Melder mindestens 8 Zeichen freie Beschreibung des Verstoßes; alle `Other`-Meldungen gegen ein Werk werden zu einem einzigen gemeinsamen `Other reason`-Fall zusammengeführt, und der selbst verfasste Text bleibt je Melder erhalten. Das Einreichen kostet eine **Kaution von 20 INK**, die erhoben wird, wenn der Rat des Falls besetzt ist.

**Übersetzungsmeldungen.** Ein Leser kann ein bestimmtes übersetztes Kapitel wegen **Übersetzungsqualität** oder **Sonstiges (selbst verfasst)** ohne jede Kaution markieren. Meldungen gegen dasselbe Werk und dieselbe Sprache werden zu einem Übersetzungsfall zusammengeführt. Ein dort bestätigter Verstoß geht zuerst an den Übersetzer — der **72 Stunden** hat, um den Befund anzunehmen oder mit einer Ratsprüfung anzufechten — und erst danach an den Autor, dessen Optionen eine zu den Akten genommene Verwarnung oder die Vertragsbeendigung sind.

**Kapazitätsschwelle.** Das Meldezentrum einer Sprache öffnet nur, solange mindestens **20 Moderatoren ACTIVE einsprachige Zertifikate in dieser Sprache halten**. Meldungen, die davor eingereicht werden, warten in einer **Warteschlange**: Es wird keine Kaution erhoben, das Werk bleibt sichtbar, und es gibt keine Verjährung. Die Aktivierung geschieht automatisch — bei einer neuen Einreichung, einer Roster-Änderung, einer Zertifikatsänderung oder planmäßiger Verarbeitung — und das 30-Tage-Erhebungsfenster jeder wartenden Meldung startet gleichzeitig. Melder mit zu kurzem Guthaben erhalten eine **14-tägige Nachfrist**; ein Platz, der dann weiterhin nicht zahlen kann, wird ungültig und aus der Fünf-Leser-Schwelle herausgerechnet, ohne dass Geld verloren geht, weil keines gehalten wurde.

**Fallbearbeitung.** Fünf verschiedene Leser innerhalb von 30 Tagen öffnen einen Fall, der danach von einem blinden Rat entschieden wird (Abschnitt 6.5). Moderatoren sehen Fälle nur in ihrer zertifizierten Sprache, nie einen Fall, den sie selbst gemeldet haben, nie einen Fall mit Bezug zu ihrem eigenen Werk oder Vertrag, und immer unter einem anonymen Code. Zertifizierte Moderatoren können das vollständige Melde-Roster des Falls öffnen: jede Einreichung, jeden Beleg, jeden Umfang und jeden Zeitstempel, jeweils als `Anonymous #N` gekennzeichnet — Melder-Identitäten werden niemals angezeigt, nicht einmal gegenüber Moderatoren.

Die Zustände sind explizit: `Collecting reports`, `Pending · center not open`, `Blind council · 24h per seat`, `Extended 48h · missing votes`, `Suspended · council could not conclude`, `Under appeal`, `Closed · violation`, `Closed · no violation`, `Removed · quorum not met`, `Violation confirmed · translator response`, `Appeal won · cleared` und die Autor-Zustände nach der Entscheidung (`Reminded · contract kept`, `Contract terminated`).

### 3.7 Guthaben

Das Guthaben besteht aus drei Teilen, die immer gemeinsam sichtbar sind:

1. **Gesamtvermögen** — verfügbar plus gesperrt, mit einer Anzeigen/Verbergen-Steuerung.
2. **Verfügbares Guthaben** — jetzt ausführbares INK, mit einem Pi-Äquivalent und den Aktionen `＋ Top up INK` und `↗ Withdraw Pi to my wallet`.
3. **Gesperrtes Guthaben** — total gesperrtes INK, die Zahl der gesperrten Posten und eine `View details`-Aktion.

Gesperrtes INK lebt in benannten Behältern: `tip`, `translation_90d`, `story_deposit_90d`, `report_deposit_30d`, `appeal_100`, `stake_ink`, der Bewerbungskaution des Übersetzers (`translator_pool`), den Bewertungsplätzen (`review_stake`) und dem Sitzungs-Fonds (`review_pool`). Jede Zeile zeigt ihre Bezeichnung, den Betrag, das Freigabedatum und den Zustand.

Die Aufstockung erfragt einen INK-Betrag, zeigt die Pi-Umrechnung vor der Bestätigung und schreibt INK erst nach verifizierter Pi-Zahlung gut. Die Auszahlung wandelt verfügbares INK zum festen Kurs in Pi um, berechnet eine Netzwerkgebühr von **0.01 Pi** und sendet an die verknüpfte Wallet.

Die Hauptbuch-Historie hat zwei Filter: fünf Quellgruppen (alle; Freischaltung und 1%-Einladung; Trinkgeld und Auf-/Auszahlung; Kaution, Bewertung und Meldung; Stake und 90-Tage-Sperren) und acht Zustände (alle; verfügbar; 90 Tage gesperrt; wartend auf Abgleich-Aufstockung; nach Verstoß zurückgegeben; zurückgeholt; abgeschlossen; gestakt). Jede Zeile zeigt den Transaktionstyp, den INK-Betrag mit Vorzeichen, die Pi-Umrechnung, den betroffenen Guthabenbereich, den Zeitstempel und den Transaktionscode. Ein Tipp auf die Zeile erläutert die Berechnung, die Quelle des echten INK, die 90-Tage- oder 48-Stunden-Marke und den aktuellen Zustand. Beträge werden auf 0.01 INK abgerundet. Autoren- und Übersetzerverdienste gehen direkt in das 90 Tage gesperrte Guthaben und verringern niemals das verfügbare Guthaben.

### 3.8 Profil und Einstellungen

Das Profil zeigt Identität, Abzeichen, Zertifikate, Leseeinstellungen, Benachrichtigungseinstellungen und Kontowechsel. Anzeigename sind plattformweit eindeutig: Das Speichern eines vergebenen Namens wird abgelehnt, ohne Unterschied zwischen Groß- und Kleinschreibung.

Die Sprachkarte sitzt in den Einstellungen. Sie zeigt die aktuelle Oberflächensprache, ihren einheimischen Namen, ihren englischen Namen und ob sie eine vollständige oder eine KI-Übersetzung ist, und bietet `Choose language`.

**Spracheinstellungen und Whitepaper sind zwei getrennte Blöcke.** Direkt unter `My certificates` sitzt, oberhalb der Einstellungen, ein Block `About the platform` mit der Schaltfläche `Whitepaper`; er ist kein Teil der Sprachkarte. Er öffnet dieses Dokument in der aktuellen Oberflächensprache, mit dem Hinweis, dass der englische Text maßgeblich ist. Die Schaltfläche ist in allen zwölf festen Sprachen vorhanden und ändert die Oberflächensprache nie von selbst.

Die Leseeinstellungen decken den Standardhintergrund (hell, Sepia, dunkel), die Schriftgröße, den Zeilenabstand, den Lesemodus (vertikales Scrollen oder Seite für Seite) und den Hinweis zum Kopierschutz-Wasserzeichen ab. Benachrichtigungen werden über einen einzelnen **Hauptschalter** (`Turn on notifications`, standardmäßig an) gesteuert; wenn er an ist, sammelt die Glocke in Entdecken neue Kapitelveröffentlichungen, Meilenstein-Notizen des Autors, Melde- und Einspruchsergebnisse und INK-Guthabenbewegungen, mit einem Ungelesen-Badge (gekapselt bei `9+`) sowie der Lese- und Löschen-Aktion je Eintrag. Die Verknüpfung eines Einladungs-Codes ist eine einmalige Aktion: Nach der Verknüpfung werden das Eingabefeld und die Provisions-Verknüpfungen aus dem Profil entfernt.

### 3.9 Systemarchitektur

INKBAY besteht aus sechs Diensten mit engen Zuständigkeiten.

- **Client.** Eine Godot-4.5-Anwendung (ausgeliefert in Summer Engine) stellt jeden oben beschriebenen Bildschirm bereit, plus Offline-Lesen bereits freigeschalteter Kapitel. Der Client entscheidet nie über ein Guthaben; er rendert den Serverzustand.
- **Katalog- und Inhalts-API.** Liefert Werke, Kapitel-Metadaten, Berechtigungen und Kapitelseiten. Kapitelkörper liegen im Objektspeicher hinter einem CDN; die API stellt kurzlebige signierte URLs aus, die an Konto und Sitzung gebunden sind.
- **Hauptbuchdienst.** Ein nur anhängendes Doppelbuchungs-Hauptbuch. Jede Operation ist eine Transaktion mit einem Idempotenzschlüssel, und die Summe der Buchungen ist immer null. Es gibt keinen Endpunkt, der ein Guthaben direkt schreibt.
- **Pi-Gateway.** Legt eine kontobezogene Einzahlungsreferenz an, verifies eingehende Pi dagegen, schreibt INK zu 100 INK pro Pi gut, stellt Auszahlungen in eine Warteschlange, zieht die Gebühr von 0.01 Pi ab und protokolliert die On-Chain-Transaktions-id.
- **Prüfdienste.** Der Übersetzungsmarkt, das Bewertungszentrum und das Meldezentrum, jeder mit eigenen Kautions, Fristen, Anonymitätsregeln und Prüfspuren.
- **Arbeiter.** Zeitgesteuerte Jobs geben 90-Tage-Erlöse frei, geben Geschichtentreuhand frei, öffnen und schließen 10-Tage-Bewertungssitzungen, laufen die 24-Stunden-Ratsschichten und den 48-Stunden-Abstimmungstrichter, lassen die 72-Stunden-Einspruchsfenster verfallen, aktivieren Warteschlangen, wenn eine Sprache ihren Zensus erreicht, begleichen Abgleichsschulden und senden Benachrichtigungen.

Im ausgelieferten Demo-Build läuft der Client gegen einen simulierten Speicher mit denselben Regeln; Demo-Guthaben und On-Chain-Ereignisse betreffen nie echtes Geld. Der gehostete Build ersetzt den simulierten Speicher durch die obigen Dienste, ohne eine Regel dieses Dokuments zu ändern.

---

## 4. Die drei Sprachebenen

Sprache ist die häufigste Verwirrungsquelle in einem übersetzten Markt, deshalb trennt INKBAY sie in drei Ebenen, die nie gegeneinander schreiben.

### 4.1 Ebene 1 — Oberflächensprache

Die Oberflächensprache ist eine Eigenschaft des Lesers, nicht des Inhalts. Sie wird als `app_language` gespeichert, ist standardmäßig `en` und wechselt in dem Moment, in dem der Leser im Profil eine andere Sprache wählt.

Zwölf Sprachen sind festgelegt und vollständig übersetzt: Englisch, Vietnamesisch, Chinesisch, Japanisch, Koreanisch, Spanisch, Französisch, Deutsch, Portugiesisch, Russisch, Indonesisch und Thai. Jede andere Sprache der Weltkatalog wird per KI-Übersetzung angeboten, hinter einem ausdrücklichen Hinweis, dass Terminologie vom englischen Text abweichen kann, mit einem Ein-Tipp-Weg zurück zum Englischen und einem Schlüssel-für-Schlüssel-Rückfall auf Englisch, wenn eine Zeichenkette fehlt.

Die Oberflächensprache ändert Navigation, Knöpfe, Erläuterungen, Hilfethemen und dieses Whitepaper. Sie ändert nichts an der Muttersprache des Lesers, seinen Zertifikaten, den Sprachen, die er übersetzen darf, oder der Sprache eines Werks.

### 4.2 Ebene 2 — Zertifizierungssprachen

Die Zertifizierung ist eine Menge getrennter, richtungsgebundener Nachweise. Jede Prüfung ist kostenlos, zahlt nichts, und nach einem Misserfolg wartet man eine Abklingzeit statt einer Gebühr.

**Muttersprachzertifikat.** Belegt, dass ein Konto eine Sprache wie ein Muttersprachler lesen und schreiben kann. Zwölf Fragen in drei gewichteten Gruppen, Bestehen ab 80, mindestens 90 Sekunden und 72 Stunden Rücktritts-Abklingzeit. Ein Bestehen schaltet die Gutachterprüfung und das Muttersprachler-Gutachterabzeichen für diese Sprache frei.

**Übersetzerzertifikat.** Wird pro geordnetem Sprachpaar ausgestellt — Chinesisch nach Vietnamesisch ist ein anderes Zertifikat als Vietnamesisch nach Chinesisch. Dreizehn Fragen in drei Gruppen (`NOVEL`-Handwerk ×5, `COMIC`-Handwerk ×5, Richtlinien ×3) mit Gewichten 35/35/30, Bestehen ab 80, und kritische Kategorien (falsche Richtung, Identität, Interessenkonflikt, Münze) lassen den Versuch ungeachtet der Gesamtsumme durchfallen. Zustände sind `NOT_STARTED`, `PENDING_REVIEW` und `ACTIVE`; eine ausstehende Prüfung blockiert eine Wiederholung.

**Gutachterzertifikat.** Verlangt zuerst ein aktives Muttersprachzertifikat für dieselbe Sprache. Zwölf Fragen in drei Gruppen mit Gewichten 30/40/30 — Bewertungsregeln, Übungsvergabe, Fallurteile —, Bestehen ab 80, mindestens 90 Sekunden, 72 Stunden Abklingzeit. Es schaltet das Bewertungszentrum für genau diese Sprache frei.

**Moderatorzertifikat.** Zwölf Fragen in drei Blöcken — Melderegeln und Fenster (×5, 35%), Kautions und der 20/80-Fonds (×5, 35%), strukturierte Rubrikenbewertung von Akten (×2, 30%) — in einem 45-Minuten-Limit, Bestehen ab 80 mit berücksichtigten kritischen Fragen, mindestens 90 Sekunden und 72 Stunden Abklingzeit. **Ein Moderatorzertifikat deckt genau eine Sprache ab**, und diese Sprache ist die einzige, in der der Inhaber je einen Fall sehen oder abstimmen darf. Zustände sind `NONE`, `ACTIVE` und `PENDING_REVIEW`, mit möglicher Suspendierung über die Rangregeln.

Ein Zertifikat wird nie mit INK bezahlt, und ein bestandenes Zertifikat zahlt nie INK. Zertifikate regeln Verantwortung; sie sind keine Belohnungen. Die Zahl der ACTIVE Moderatorzertifikate pro Sprache ist auch der Zensus, der entscheidet, ob das Meldezentrum dieser Sprache öffnen darf (Abschnitt 3.6).

### 4.3 Ebene 3 — Werksprachen

Jedes Werk erklärt bei der Erstellung eine **Originalsprache**. Dieser Wert ist nach der Veröffentlichung unveränderlich, weil Kapitelpreise, Übersetzungsverträge, Zertifikate und Erlösaufteilungen alle von ihm abhängen.

Jede Übersetzung erklärt genau eine **Zielsprache** und wird ihre eigene Ausgabe mit eigenen Kapiteln und eigenen Berechtigungen. Ein Werk hat also eine Originalausgabe und null oder mehr übersetzte Ausgaben, und Leser wählen, welche Ausgabe sie lesen.

Die Leseroberfläche zeigt die Ausgabensprache auf der Werkseite und im Leser, und die Filter in Entdecken arbeiten auf der Ausgabensprache, nicht auf der Oberflächensprache.

### 4.4 Regeln, die die Ebenen trennen

- Der Wechsel der Oberflächensprache ändert nie die Muttersprache, ein Zertifikat, ein Übersetzungspaar oder die Sprache eines Werks.
- Ein Muttersprachzertifikat für Sprache X berechtigt nicht dazu, aus X oder nach X zu übersetzen; nur das exakte geordnete Paar tut das.
- Ein Übersetzerzertifikat berechtigt nicht zur Begutachtung; das tut ein Muttersprachzertifikat plus ein Gutachterzertifikat.
- Ein Gutachterzertifikat berechtigt nicht zur Moderation; das tut ein Moderatorzertifikat.
- Ein Moderatorzertifikat gewährt nie Zugang zu Fällen in einer anderen als seiner eigenen Sprache, und Paar-Zertifikate zählen nie auf einen Zensus.
- Die Originalsprache eines Werks kann nach der Veröffentlichung nicht bearbeitet werden, und die Zielsprache einer Übersetzung nicht nach ihrer ersten bezahlten Freischaltung.
- Eine Übersetzung kann ohne einen aktiven Vertrag mit veröffentlichter Aufteilung nicht verkauft werden.

### 4.5 Die zwölf festen Sprachen

| Code | Sprache | Ebene 1 | Ebene 2 | Ebene 3 |
|---|---|---|---|---|
| `en` | Englisch | Vollständige Oberflächenübersetzung | Muttersprach-, Übersetzer-, Gutachter- und Moderatorprüfung | Gültige Original- und Zielsprache |
| `vi` | Vietnamesisch | Vollständige Oberflächenübersetzung | Muttersprach-, Übersetzer-, Gutachter- und Moderatorprüfung | Gültige Original- und Zielsprache |
| `zh` | Chinesisch | Vollständige Oberflächenübersetzung | Muttersprach-, Übersetzer-, Gutachter- und Moderatorprüfung | Gültige Original- und Zielsprache |
| `ja` | Japanisch | Vollständige Oberflächenübersetzung | Muttersprach-, Übersetzer-, Gutachter- und Moderatorprüfung | Gültige Original- und Zielsprache |
| `ko` | Koreanisch | Vollständige Oberflächenübersetzung | Muttersprach-, Übersetzer-, Gutachter- und Moderatorprüfung | Gültige Original- und Zielsprache |
| `es` | Spanisch | Vollständige Oberflächenübersetzung | Muttersprach-, Übersetzer-, Gutachter- und Moderatorprüfung | Gültige Original- und Zielsprache |
| `fr` | Französisch | Vollständige Oberflächenübersetzung | Muttersprach-, Übersetzer-, Gutachter- und Moderatorprüfung | Gültige Original- und Zielsprache |
| `de` | Deutsch | Vollständige Oberflächenübersetzung | Muttersprach-, Übersetzer-, Gutachter- und Moderatorprüfung | Gültige Original- und Zielsprache |
| `pt` | Portugiesisch | Vollständige Oberflächenübersetzung | Muttersprach-, Übersetzer-, Gutachter- und Moderatorprüfung | Gültige Original- und Zielsprache |
| `ru` | Russisch | Vollständige Oberflächenübersetzung | Muttersprach-, Übersetzer-, Gutachter- und Moderatorprüfung | Gültige Original- und Zielsprache |
| `id` | Indonesisch | Vollständige Oberflächenübersetzung | Muttersprach-, Übersetzer-, Gutachter- und Moderatorprüfung | Gültige Original- und Zielsprache |
| `th` | Thai | Vollständige Oberflächenübersetzung | Muttersprach-, Übersetzer-, Gutachter- und Moderatorprüfung | Gültige Original- und Zielsprache |

---

## 5. Die Ökonomie: 100 INK = 1 Pi

### 5.1 Eine Einheit, ein Kurs

INK ist die Recheneinheit innerhalb von INKBAY. Sein einziger Preis ist fest: **100 INK = 1 Pi**, in beide Richtungen, ohne Spread und ohne schwankenden Kurs. Jeder Bildschirm, der INK zeigt, zeigt auch das Pi-Äquivalent zu diesem Kurs, damit ein Leser immer weiß, was ein Kapitel in Pi kostet.

Es gibt keine zweite Währung. Kein Premium-Guthaben, kein Plattform-Token, kein Governance-Token, keine Punkte, die sich später in INK umwandeln. Eine einzelne Einheit hält die Preise lesbar und macht das Hauptbuch prüfbar.

### 5.2 Entstehung und Vergehen

INK hat genau zwei monetäre Operationen.

**Ausgabe bei Einzahlung.** Ein Leser sendet Pi an die Abwicklungsadresse mit der Kontoreferenz. Wenn die Pi-Übertragung bestätigt ist, bucht das Gateway den Pi-Eingang im Reserve-Hauptbuch, schreibt 100 INK pro Pi dem verfügbaren Guthaben des Lesers gut und hält das empfangene Pi im Abwicklungstresor.

**Vernichtung bei Auszahlung.** Ein Leser beantragt die Auszahlung verfügbaren INK. Das Hauptbuch belastet das Guthaben des Lesers und gutschreibt es dem Auszahlungs-Verrechnungskonto, das Gateway sendet Pi zu 100 INK pro Pi abzüglich einer Netzwerkgebühr von **0.01 Pi**, und das INK wird mit Bestätigung der Übertragung zerstört. Die Gebühr wird in Pi gebucht, nie in neu erzeugtem INK.

Beispiel: Ein Leser zahlt 5 Pi ein und erhält 500 INK. Später hebt der Leser 500 INK ab und erhält nach der Gebühr von 0.01 Pi 4.99 Pi. Die 500 INK existieren nicht mehr.

Kein anderer Prozess erzeugt INK. Nicht Zertifikate, nicht Empfehlungen, nicht Staking, nicht Moderationsbelohnungen, nicht Aktionen, nicht Rückerstattungen, nicht Entschädigungen. Alles, was einen Teilnehmer bezahlt, bewegt INK, das bereits im Hauptbuch steht.

### 5.3 Hauptbuch und Rundung

Das Hauptbuch ist doppelbuchtig und nur anhängend. Jede Transaktion hat einen Idempotenzschlüssel, einen Typ, einen Zeitstempel und eine Menge von Buchungen, deren Summe null ist. Eine Wiederholung derselben Anfrage mit demselben Schlüssel erzeugt nie eine zweite Transaktion. Es gibt keinen Code-Pfad, der ein gespeichertes Guthaben direkt aktualisiert.

Alle Geldrechnungen verwenden Fixpunkt-Beträge mit zwei Dezimalstellen. Die Division wird auf Pool-Ebene und an jedem einzelnen Anteil auf **0.01 INK** abgerundet. Der Rest wird nie verworfen und nie an die Plattform gezahlt: Er wird auf das Konto **Abgleichüberschuss** mit einem Fallcode der Form `RCN-<case>` gebucht (Bewertungssitzungen nutzen `RCN-RV-*`). Jede Aufteilung erfüllt damit `sum(shares) + surplus = pool`, und jede Aufteilung meldet `balanced = true`.

Daraus folgen drei Konsequenzen. Erstens kann kein Teilnehmer mehr erhalten, als der Pool enthält. Zweitens ist die Summe aller Guthaben plus aller Pools plus aller Überschusskonten zwischen Ein- und Auszahlungen konstant. Drittens ist jede Rundungsdifferenz sichtbar, benannt und prüfbar, statt zu verschwinden.

### 5.4 Erlösverteilung: 90% / 1% / 9%

Jede bezahlte Kapitel-Freischaltung wird nach derselben Regel geteilt.

| Empfänger | Anteil am Freischaltungspreis | Hinweise |
|---|---|---|
| Urheberseite (Autor, und Übersetzer, wenn die Ausgabe übersetzt ist) | **90%** | Originalwerk: Der Autor erhält alle 90%. Übersetzung: Autor und Übersetzer teilen die 90% nach dem veröffentlichten Vertrag. |
| Einladungsprogramm | **1%** | Wird nur gezahlt, wenn der Käufer eingeladen war und die Freischaltung eine bezahlte Kapitel-Freischaltung ist. Aus der Plattformgebühr entnommen. |
| Plattformbetrieb | **9%** | Infrastruktur, Zahlungsabwicklung, Prüfbetrieb, Support und Rücklagen. |

Die Bruttogebühr der Plattform ist **10%**. Die 1% Einladungsprovision wird aus diesen 10% entnommen, also ist die Aufteilung immer 90 / 1 / 9 und nie 90 / 1 / 10. Wenn es keinen Einlader gibt, erhält die Plattform die vollen 10%; die Urheberseite erhält weiterhin 90%.

Die Zuteilung wird pro Freischaltung angewendet, nicht pro Monat, nicht nach Autorenstufe und nicht nach Kampagne. Eine Änderung dieser Prozentsätze ist eine versionspflichtige Änderung dieses Dokuments und der Transaktionstypen des Hauptbuchs.

### 5.5 Übersetzungsaufteilungen

Eine übersetzte Ausgabe hat dieselbe Plattformgebühr von 10% und dieselbe Urheberseite von 90%. Die Urheber-90% werden nach dem Vertrag geteilt, den der Autor in der Ausschreibung veröffentlicht hat.

| Übersetzeranteil | Autorenanteil | Plattformbetrieb | Einladungsprogramm | Urheberseite gesamt |
|---|---|---|---|---|
| 10% | 80% | 9% | 1% | 90% |
| 30% | 60% | 9% | 1% | 90% |
| 50% | 40% | 9% | 1% | 90% |
| 80% | 10% | 9% | 1% | 90% |

Die Bruttogebühr der Plattform ist immer 10%: 9% an den Betrieb plus 1% an das Einladungsprogramm. Wenn der Käufer nicht eingeladen war, behält die Plattform die vollen 10%, und die Urheberseite erhält weiterhin 90%.

Der Übersetzeranteil wird in 1-Punkt-Schritten zwischen 10% und 80% gewählt. Er ist bearbeitbar, bis ein Übersetzer förmlich verpflichtet ist, und danach gesperrt. Hat eine Ausgabe keinen Vertrag oder keine veröffentlichte Aufteilung, wird die Freischaltung mit `split_unset` blockiert; es gibt keine implizite Vorgabe.

Die anteilige Abrundung gilt für den Übersetzer, den Plattformbetriebsanteil und die Einladungsprovision, und der Autor erhält den Rest, damit alle Anteile exakt den Kapitelpreis ergeben. Deshalb kann der Autorenbetrag einen Cent höher sein als eine naive Prozentrechnung.

### 5.6 Trinkgelder

Ein Trinkgeld wird aus verfügbarem INK gezahlt und **zu 100% dem verfügbaren Guthaben des Empfängers** gutgeschrieben. Keine Plattformgebühr, keine Einladungsprovision, keine 90-Tage-Sperre und keine Rückerstattungspflicht, wenn das Werk später als verletzend befunden wird. Trinkgelder sind eine direkte Übertragung vorhandenen INK zwischen Leser und Urheberseite, gebucht als Hauptbuchtransaktion.

### 5.7 Die 90-Tage-Sperre für Erlöse

Freischaltungserlöse werden dem **90 Tage gesperrten Guthaben** gutgeschrieben, nicht dem verfügbaren Guthaben. Die Sperre hat einen einzigen Grund: Ein Verstoß, der innerhalb des Sperrfensters gefunden wird, kann rückgängig gemacht werden, ohne dem bereits abgehobenen Geld des Autors hinterherlaufen zu müssen.

Nach 90 Tagen ohne bestätigten Verstoß wird der Erlös vollständig an das verfügbare Guthaben freigegeben. Gesperrte Erlöse bleiben das Geld des Autors; sie erscheinen im Gesamtvermögen, sind im Hauptbuch sichtbar und können bis zur Freigabe nicht ausgegeben, gestakt oder abgehoben werden.

Die Sperre gilt pro Erlösposten, nicht pro Konto. Jede Kapitel-Freischaltung erzeugt ihren eigenen datierten Eintrag, daher erfolgen Freigaben fortlaufend statt in einem jährlichen Ereignis.

### 5.8 Das Einladungsprogramm

Ein Konto kann einen Einladungs-Code teilen. Wenn ein Eingeladener ein bezahltes Kapitel mit verfügbarem INK freischaltet, verdient der Einlader **1% dieses Freischaltungspreises**, entnommen aus der Plattformgebühr. Die Provision wird **90 Tage** überprüft und zurückgeholt, wenn das Werk später als verletzend bestätigt wird.

Jedes Konto hält genau einen persönlichen Einladungs-Code: **sechs Zeichen**, immer mit mindestens einem Großbuchstaben, einem Kleinbuchstaben und einer Ziffer, plattformweit eindeutig und groß-/kleinschreibungssensitiv. Eine Kollision regeneriert den Code vor der Speicherung. Die Verknüpfung geschieht einmalig im Profil, und das Eingabefeld wird danach zusammen mit den Provisions-Verknüpfungen ausgeblendet; ein Code kann nie sein eigener Einlader sein, und kein Code erzeugt je INK.

Die Provision ist auf bezahlte Kapitel-Freischaltungen beschränkt. Trinkgelder, Kautions, Einsätze, Zertifikatsgebühren (die null sind) und Aufstockungen erzeugen keine Provision. Der Einladungs-Code ist nach der Festlegung gesperrt, und die Freischaltungshistorie des Eingeladenen sowie die angesammelte Provision sind in Guthaben → Earn INK sichtbar.

### 5.9 Rechenbeispiele

**Originalwerk, 50 INK, eingeladener Leser.** Autor 45.00 INK, Plattform 4.50 INK, Einlader 0.50 INK. Der Autorenbetrag ist 90 Tage gesperrt; der Einladerbetrag wird 90 Tage überprüft.

**Übersetztes Werk, 50 INK, Übersetzeranteil 30%, eingeladener Leser.** Übersetzer 15.00 INK, Autor 30.00 INK, Plattform 4.50 INK, Einlader 0.50 INK. Die Plattform gesamt sind 5.00 INK, das ist die Bruttogebühr von 10%.

**Rundung, 10.01 INK, Übersetzeranteil 33%.** Übersetzer floor(10.01 × 0.33) = 3.30 INK; Plattform floor(10.01 × 0.10) = 1.00 INK; Autor 10.01 − 3.30 − 1.00 = 5.71 INK. Die Aufteilung ist ausgeglichen, und es entsteht kein Überschuss, weil der Autor den Rest aufnimmt.

**Einzahlung und Auszahlung.** 5 Pi werden zu 500 INK. Die Auszahlung der vollen 500 INK ergibt nach der Gebühr von 0.01 Pi 4.99 Pi. Das Gesamtvermögen des Lesers sinkt auf null, und die 500 INK werden verbrannt.

### 5.10 Was INK nicht ist

INK ist eine vorausbezahlte Recheneinheit für Inhalte auf INKBAY. Es ist kein Wertpapier, kein Anteil, kein Anspruch auf Plattformumsatz, kein Governance-Token und kein Anlageprodukt. Es zahlt keine Zinsen und keine Staking-Rendite. Sein Pi-Wert ist durch das Produkt festgesetzt, während der Marktwert von Pi selbst außerhalb der Kontrolle von INKBAY liegt. Das Halten von INK setzt den Inhaber denselben Risiken aus wie das Halten von Pi, plus dem Risiko, dass der Dienst in einer Rechtsordnung nicht verfügbar, beschränkt oder eingestellt ist.

INK bewegt sich zwischen Konten nur über dokumentierte Flüsse: Freischaltung, Trinkgeld, Einzahlung, Auszahlung, Treuhand, Rückerstattung, Aufteilung, Einspruch, Bewertungspool und Einsatz. Es gibt keine freie Peer-to-Peer-Überweisung.

---

## 6. Kautionen, Moderation, Prüfungen und die 90-Tage-Rückholung

### 6.1 Geschichtentreuhand: 1,000 INK für 90 Tage

Das Veröffentlichen einer Geschichte sperrt **1,000 INK** vom verfügbaren Guthaben des Autors für **90 Tage**. Die Treuhand ist keine Gebühr. Wenn kein Verstoß bestätigt wird, kehrt sie am Ende der Frist vollständig in das verfügbare Guthaben zurück.

Die Treuhand gilt pro Werk, nicht pro Konto. Ein zweites Werk zu veröffentlichen sperrt eine zweite 1,000 INK. Die Sperre ist im Guthaben als `story_deposit_90d`-Posten mit Anlagedatum, Freigabedatum und Zustand sichtbar.

Wird das Werk als verletzend bestätigt, verfällt die Treuhand sofort — die 90-Tage-Laufzeit muss nicht ablaufen — und wird zu dem in Abschnitt 6.6 beschriebenen Pool. Legt der Autor Einspruch ein und verliert, tritt die Einspruchskabution von 100 INK demselben Pool bei.

### 6.2 Bewerbungskabution für Übersetzungen: 200 INK und eine 30-Tage-Warteschlange

Die Bewerbung als Übersetzer eines Werks verlangt ein `ACTIVE` Übersetzerzertifikat für das exakte geordnete Paar und eine Kaution von **200 INK**. Die Kaution wird während des Wartens in Treuhand gehalten.

Die Warteschlange dauert **30 Tage**. Wer die Warteschlange verlässt oder sie auslaufen lässt, erhält die vollen 200 INK zurück (die Oberfläche markiert den Platz als `Expired · 200 INK refunded`). Sobald der Autor eine Bewertungssitzung öffnet, werden die 200 INK zur Basis des Sitzungs-Pools und gehen nicht an den Bewerber zurück; sie sind der Preis dafür, das Werk von zertifizierten Gutachtern prüfen zu lassen.

Die Auswahl eines Übersetzers verpflichtet genau die bereits gehaltenen 200 INK; der Autor zahlt bei der Auswahl nichts extra. Ein Kandidat, der länger als 30 Tage gewartet hat, hinterlässt eine Markierung am Werk, damit der Autor eine neue Ausschreibung öffnen kann.

### 6.3 Bewertungssitzungen: der (200 + 2N)-Pool

Eine Sitzung besetzt bis zu zwölf Muttersprachler-Gutachter für die Sprache der Probe; jeder besetzte Gutachter sperrt **2 INK**. Die Sitzung läuft **10 Tage** ab der Besetzung. Eine Prüfung ist nur gültig, wenn alle vier Kriterien (Treue, Natürlichkeit, Anrede & Ton, keine Maschinenübersetzung) mit 1–5 bewertet sind, die Entscheidung des Gutachters zu der vom Konsens-Median implizierten Entscheidung passt, der Gesamtcore innerhalb von 1.25 um diesen Median liegt, der Kommentar mindestens 20 Zeichen hat und der Gutachter authentifiziert ist mit einem Vertrauensscore von mindestens 70 und vollständig mitgewirkt hat.

Bei der Abrechnung ist der Pool **200 + 2N INK** (N besetzte Gutachter) und wird unter gültigen Gutachtern gewichtet nach Gutachterstufe verteilt — **Stufe 1 mit 1,000‰, Stufe 2 mit 1,500‰** (Stufe 2 verlangt Vertrauensscore ≥ 90). Fünf Gutachter der Stufe 1 auf einer Basis von 200 INK verdienen daher etwa 40 INK je Person. Gutachter, deren Einträge übersprungen oder ungültig sind, verlieren ihre 2 INK an den Pool; besetzte Gutachter, die nie einreichen, verfallen ebenfalls. Anteile werden auf Cents abgerundet, und der Rest geht an den Abgleichüberschuss `RCN-RV-*`, wodurch `paid + remainder = pool` gilt.

Der Autor erhält nur aggregierte Zahlen — Medianscores je Kriterium, Konsensentscheidung, Zahl gültiger Prüfungen — niemals den Kommentarwortlaut.

### 6.4 Lesermeldungen: 20 INK, fünf Leser und die Zensus-Schwelle

Eine Lesermeldung gegen ein Originalwerk kostet eine Kaution von **20 INK** und nennt eine von vier Grundgruppen: Verstoß gegen die Inhaltsrichtlinien, Urheberrecht / unbefugte Vervielfältigung (Originalschöpfungen), gefälschte Quelle / Identitätsanmaßung (angegebene Web2-Quellen) oder `Other`, wo der Melder den Grund selbst in mindestens 8 Zeichen schreibt. Alle `Other`-Meldungen auf ein Werk werden zu einem einzigen Fall zusammengeführt; der freie Text bleibt darin je Melder erhalten.

Eine einzelne Meldung öffnet keinen Fall. Zwei Schwellen müssen beide erfüllt sein:

1. **Schwellenwert.** **Fünf verschiedene Leser** müssen dasselbe Werk innerhalb von **30 Tagen** ab Öffnung des Fallfensters melden. Unter fünf beim Schließen des Fensters wird jede Kaution vollständig erstattet, und der Fall verfällt.
2. **Zensus.** Die Fallsprache muss **mindestens 20 ACTIVE einsprachige Moderatorzertifikate** haben. Wenn nicht, liegt der Fall in der **Warteschlange**: Es werden keine Kautions erhoben, nichts wird gegen das Werk angewendet, und es gibt keine Höchstwartezeit. Wenn der Zensus erreicht ist, aktiviert sich das Zentrum — bei der nächsten Einreichung, Roster-Änderung, Zertifikatsänderung oder planmäßigen Durchsicht —, die Fenster aller wartenden Melder starten gleichzeitig, und die Kautions von 20 INK werden dann gesperrt. Ein Melder mit zu kurzem Guthaben hat **14 Tage**, um aufzustocken; ein Platz, der weiterhin nicht finanzieren kann, wird ungültig und aus der Fünf-Leser-Zahl herausgenommen.

Sobald beide Schwellen passiert sind, geht der Fall in den blinden Rat.

### 6.5 Der blinde Rat

Ein Fall wird von einem Rat entschieden, der blind aus dem zertifizierten Pool seiner Sprache zusammengesetzt wird — Sitzbesetzung und Identitäten bleiben vor den Wählern verborgen — und dessen Größe sich nach den Rangstufen des Pools richtet:

| Regel | Wert |
|---|---|
| Sitze | floor(40% von Stufe 1) + floor(30% von Stufe 2) + floor(10% von Stufe 3) |
| Rückfall | floor(60% von Stufe 1), wenn keine Moderatoren der Stufe 2 oder 3 existieren |
| Abrundung | immer streng — ein dünner Pool darf weniger Sitze besetzen als erwartet, nie aufgestockt |
| Sitzquelle | die Rangstufen-Aufstiegstreppe in Abschnitt 8.5, nicht der Prüfungsscore des Zertifikats |
| Schicht | jeder Sitz muss innerhalb von **24 Stunden** abstimmen ("My shift") |
| Verspäteter Sitz | der Fall wird neu zugewiesen, bis zu **3 Neuzuweisungen pro Fall** |
| Nichterscheinungsstrafe | der verpasste Sitz wird **7 Tage** je Verstoß suspendiert, kumulative Obergrenze **30 Tage** |

Ein Fall darf vorzeitig enden, wenn **100% der Sitzstimmen eingegangen sind**; eine Rückfall-Entscheidung braucht mindestens **2/3 der Sitze mit Beteiligung** und mindestens **60% der abgegebenen Stimmen gültig**. Sonst gilt die Trichterregel: **mindestens 10 gültige Stimmen innerhalb von 48 Stunden**, eine automatische **48-Stunden-Verlängerung**, wenn Stimmen fehlen, wobei abgegebene Stimmen erhalten bleiben.

| Ergebnis | Regel |
|---|---|
| Konsens | Stimmen, die zum späteren Urteil passen, entscheiden es; eine Stufe-1-Übereinstimmung von 90%+ kann vorzeitig schließen. |
| Unter 10 Stimmen nach Verlängerung | der Fall wird entfernt; alle Melder-Kautions und alle Moderator-Einsätze werden vollständig erstattet; nichts wird gegen das Werk angewendet. |
| Rat kann nach 3 Neuzuweisungen nicht entscheiden | der Fall wird suspendiert und die Kautions erstattet; er kann nach 30 Tagen erneut gemeldet werden. |
| Gleichstand | wird konservativ als `NO_VIOLATION` gelöst; ein Fall bleibt nie in der Schwebe. |

Moderatoren stimmen nur in ihrer zertifizierten Sprache ab, nie über einen von ihnen selbst gemeldeten Fall, und immer unter einem anonymen Code. Eine gültige Stimme erhält ihren Einsatz von **5 INK** zurück; eine Stimme auf der Verliererseite eines bestätigten Verstoßes verliert ihn an den Pool.

### 6.6 Die Verstoßaufteilung: 20% / 80%

Wenn ein Verstoß bestätigt wird, ist der Pool die Summe dessen, was die Verliererseite tatsächlich verwirkt hat:

- die verwirkte **1,000 INK** Geschichtentreuhand (genommen, auch wenn die 90-Tage-Laufzeit nicht abgelaufen ist);
- die Einspruchskabution von **100 INK**, wenn ein Einspruch eingereicht und verloren wurde;
- **20 INK** von jedem Melder, dessen Einreichung auf der falschen Seite des Urteils lag;
- **5 INK** von jedem Moderator, dessen Stimme auf der falschen Seite lag.

Aus diesem Pool:

- **20%** gehen an die Leser, deren Meldungen zutrafen, zu gleichen Teilen; jeder erhält zusätzlich seine eigene Kaution von **20 INK** zurück.
- **80%** gehen an die Moderatoren, deren Stimmen zum Urteil passten, gewichtet nach ihrer Rangstufe — **Stufe 1 = 1,000‰, Stufe 2 = 1,250‰, Stufe 3 = 1,500‰**; jeder erhält zusätzlich seinen Einsatz von **5 INK** zurück.

Die Anteile werden in ganzen Cents mit Abrundung berechnet; der Rest wird als Abgleichüberschuss mit einem Fallcode wie `RCN-<case>` gebucht, sodass `paid + surplus = pool` gilt und nie eine Belohnung gemünzt wird. Erfolgt stattdessen ein Einspruchserfolg (`CLEAN`), wird vom Geld des Autors nichts genommen: **100%** der Melder-Kautions und der verwirkten Einsätze fließen zu den zutreffenden Stimmen mit denselben Stufengewichten. Leser, die für das Werk bezahlt haben, werden gesondert nach Abschnitt 6.8 erstattet — innerhalb der 90-Tage-Sperre vollständig, danach anteilig; ihre Erstattung wird nicht aus dem 20%-Melderanteil genommen.

**Rechenbeispiel.** Pool = 1,000 + 100 = 1,100 INK. Fünf zutreffende Melder teilen 220 INK, also je 44.00 INK, plus ihre Kautions von 20 INK. Sechs zutreffende Moderatoren — drei der Stufe 1, zwei der Stufe 2, einer der Stufe 3 — teilen 880 INK mit Gewichten 3,000 + 2,500 + 1,500 = 7,000 ‰-Einheiten. Eine Gewichtseinheit ist 125.714…, also erhält Stufe 1 125.71 INK, Stufe 2 157.14 INK und Stufe 3 188.57 INK. Die verteilte Summe ist 879.98 INK, und 0.02 INK werden als Abgleichüberschuss gebucht.

### 6.7 Einsprüche: 100 INK und 72 Stunden

Wenn Stufe 1 einen Verstoß annimmt, erhält der Autor die vollständige Fallakte und darf innerhalb von **72 Stunden** Einspruch einlegen, indem er **100 INK** hinterlegt. Wer innerhalb der Frist keinen Einspruch einlegt, bestätigt den Verstoß und schließt den Fonds ab.

Ein Einspruch geht an ein Gremium, das nicht über den ursprünglichen Fall abgestimmt hat — Gutachter höherer Stufe, sofern die Sprache sie hat, sonst ein zufällig gezogenes Gremium zertifizierter Moderatoren, die sich enthalten hatten. Ein gewonnener Einspruch erstattet die 100 INK und hebt den Verstoß auf; der Fall wird gemäß Abschnitt 6.6 als `CLEAN` abgerechnet. Ein verlorener Einspruch verwirkt die 100 INK in den Aufteilungspool und bestätigt das ursprüngliche Ergebnis.

Der Autor kann im Einspruchsprotokoll des Werks den Annahme- oder Ablehnungspfad und die endgültige Schlussfolgerung sehen. Meldende Leser können sehen, dass ein Einspruch eingereicht wurde, seine Leitungsstufe und das Endergebnis.

### 6.8 Die 90-Tage-Rückholung

Die 90-Tage-Sperre für Freischaltungserlöse existiert damit ein Verstoß rückgängig gemacht werden kann, ohne abgehobenem Geld hinterherlaufen zu müssen.

**Verstoß innerhalb von 90 Tagen gefunden.** Die Freigabe wird storniert, der betreffende Erlös wird zurückgeholt, und jeder Leser, der für die betroffene Ausgabe bezahlt hat, erhält das exakt von ihm gezahlte INK in sein verfügbares Guthaben zurück, gebucht als `TRANSLATION_CLAWED_BACK`. Das noch gesperrte Erlösguthaben des Autors wird zuerst verwendet; reicht es nicht, gilt die Rückholreihenfolge aus Abschnitt 6.9.

**Verstoß nach 90 Tagen gefunden.** Der Inhalt wird sofort entfernt. Erstattungen werden aus den für diese Ausgabe tatsächlich zurückgewonnenen Mitteln `S` gezahlt, anteilig zu dem, was jeder Leser zahlte `Rᵢ`, gemessen an der Gesamtsumme aller Leser dieser Ausgabe `T`: `floor(S × Rᵢ / T)`, abgerundet auf 0.01 INK. Jede Unterdeckung wird als Schuld gegen das verletzende Konto mit dem Zustand `awaiting reconciliation top-up` gebucht und automatisch beglichen, sobald weiteres INK von diesem Konto zurückgewonnen wird. Die Schuld ist für betroffene Leser im Abgleich-Block des Guthabens sichtbar.

Kein Leser wird je in neu erzeugtem INK bezahlt. Kann der zurückgewonnene Pool heute nicht jede Erstattung decken, ist der Rest eine benannte, verfolgte Verpflichtung statt eines Versprechens.

### 6.9 Rückholreihenfolge und Abgleichschuld

Wenn die Treuhand von 1,000 INK eines Autors, Erstattungen oder Strafen beigetrieben werden müssen, entnimmt INKBAY Wert in fester Reihenfolge:

1. Das verfügbare Guthaben des Kontos.
2. Noch in der 90-Tage-Sperre gesperrte Erlöse.
3. Eine gegen das Konto gebuchte Abgleichsschuld.
4. Der Betriebsrücklage-Pool, nur für den Teil, den die ersten drei nicht decken können.

Abgleichsschuld ist weder Verzeihung noch neues Geld: Sie ist eine Verpflichtung, die aus künftigen Verdiensten beglichen wird. Jeder Eintrag trägt den Fallcode, den Betrag, den Grund und den Zustand. Das Guthaben zeigt den offenen Gesamtbetrag im Block `Awaiting reconciliation top-up`.

### 6.10 Interessenkonflikte und Anti-Kollusion

- Ein Konto mit Autoren- oder Übersetzer-Abzeichen kann keine Fälle moderieren oder begutachten; bestehende Ränge pausieren automatisch, solange eine konfliktbehaftete Rolle aktiv ist.
- Ein Autor kann sein eigenes Werk nicht melden, moderieren, begutachten oder darauf staken.
- Ein unter Vertrag stehender Übersetzer eines Werks kann dieses Werk nicht moderieren und nicht darauf staken.
- Ein Melder kann nicht über den von ihm gemeldeten Fall abstimmen.
- Moderatoren und Gutachter erscheinen nur als anonyme Codes; das vollständige Melde-Roster ist für zertifizierte Moderatoren nur als `Anonymous #N`-Einträge sichtbar — die Kontoidentitäten der Melder werden darin nie angezeigt.
- Kautions machen Kollusion teuer: Eine falsche Stimme verliert echtes INK, und ein bestätigter Verstoß verteilt den Einsatz der Verlierer an die zutreffenden Teilnehmer.
- Rollen folgen immer dem angemeldeten Konto, nie einer simulierten Ansicht in einem Chat oder Vorschaubildschirm.

---

## 7. INK-Staking, Boost Score und NFTs

### 7.1 Zweck

Staking ist ein Entdeckungssignal. Ein Leser, der glaubt, dass ein Werk Aufmerksamkeit verdient, kann INK für eine gewählte Laufzeit dahinter sperren, und der Boost Score des Werks steigt. Staking ist kein Anlagevertrag: Es zahlt keine Zinsen, keine Dividende und keinen Umsatzanteil, und es erzeugt niemals INK.

### 7.2 Mechanik

Gestaktes INK wandert aus dem verfügbaren Guthaben in den Behälter `stake_ink` mit einem Fälligkeitsdatum. Laufzeiten reichen von 1 bis 180 Tage. Bei Fälligkeit kehrt das Kapital zu **100%** in das verfügbare Guthaben zurück. Vorzeitige Auszahlung wird nicht angeboten; die Laufzeit ist das Versprechen.

Die Stake-Berechtigung folgt dem angemeldeten Konto. Autoren können nicht auf ihre eigenen Werke staken, und Vertragsübersetzer nicht auf die Werke, die sie übersetzen. Wenn ein Autor seine eigene Werkseite öffnet, ist die Stake-Aktion mit der Erklärung deaktiviert, dass Eigen-Staking ausgeschlossen ist, um die Stake-Bestenliste ehrlich zu halten; ein Übersetzer sieht den entsprechenden Hinweis.

### 7.3 Laufzeitmultiplikatoren

| Laufzeit | Multiplikator |
|---|---|
| Unter 60 Tage | 1.0× |
| 60 bis 89 Tage | 1.5× |
| 90 bis 179 Tage | 2.0× |
| 180 Tage oder mehr | 3.0× |

### 7.4 Boost Score

`Boost Score = gestaktes INK × Laufzeitmultiplikator`. Der Score ist nur ein Ranking-Eingang. Er ist kein Guthaben, kein Token, nicht übertragbar und nicht einlösbar. Entdecken zeigt einen `Top Stake`-Block und eine vollständige Stake-Bestenliste, deren jede Zeile Rang, gestaktes INK, Multiplikator, Boost Score und Leseaktivität zeigt, damit ein großer Einsatz ein tatsächlich gelesenes Werk nicht still überholen kann, ohne dass die Zahlen sichtbar wären.

Beispiel: 5,000 INK für 120 Tage gestakt erzeugen 5,000 × 2.0 = 10,000 Boost Score und geben bei Fälligkeit 5,000 INK zurück.

### 7.5 Regeln, die Staking ehrlich halten

- Nur verfügbares INK kann gestakt werden; gesperrte Erlöse, Treuhand und Kautions nicht.
- Dasselbe INK kann nicht zwei Werke gleichzeitig stützen.
- Staking gewährt keine Leserechte, keine Moderationsmacht und keine Übersetzungsrechte.
- Ein Verstoßurteil beschlagnahmt den Einsatz nicht, denn der Einsatz ist keine Qualitätsgarantie; er zählt nur nicht mehr für die Bestenliste, wenn das Werk entfernt wird.
- Der Boost Score verfällt auf null bei Fälligkeit, wenn das Kapital zurückgegeben wird.

### 7.6 NFT-Status

NFTs werden im Produkt als Statuskarte mit dem Vermerk **In Entwicklung** gezeigt. Es gibt keine Münz-Aktion, keine Kauf-Aktion, keine Verkauf-Aktion und keine an NFTs hängende INK-Ausgabe.

Die beabsichtigte, noch nicht live Design ist, dass der Boost-Score-Fortschritt eines Werks das Recht freischaltet, ein NFT dieses Werks zu kaufen. Der Kauf würde in INK abgewickelt, würde kein INK prägen, würde keinen Umsatz, Wiederverkaufswert oder Gewinn versprechen und wäre optional. Jede künftige Umsetzung wird als neue Version dieses Dokuments veröffentlicht, bevor sie aktiviert wird, mit ihrem Vertrag, ihrer Verwahrung und ihrer rechtsordnungsbezogenen Analyse.

---

## 8. Rollen, Abzeichen und Zertifikate

### 8.1 Leser

Ein Leser braucht kein Zertifikat. Das Leserabzeichen zählt gelesene Kapitel und die aktuelle Lesesequenz, und es erschließt sich aus der Lesegeschichte des eigenen Kontos. Lesen ist kostenlos, wo der Autor den Preis auf null gesetzt hat, und bezahlte Kapitel verlangen eine mit verfügbarem INK gekaufte Berechtigung.

### 8.2 Autor

Das Autorenabzeichen zählt, wie viele Werke veröffentlicht sind und wie viel Treuhand gerade gehalten wird, zu 1,000 INK pro Werk. Veröffentlichen verlangt ein gültiges Pi-verknüpftes Konto, einen vollständigen Werksdatensatz und die Treuhand. Autoren verwalten ihre eigenen Werke und die Übersetzungen ihrer eigenen Werke, und sie können einen bestätigten Verstoß einmal pro Fall anfechten.

### 8.3 Übersetzer

Das Übersetzerabzeichen zählt die Sprachpaare mit einem `ACTIVE` Zertifikat. Ein Übersetzer darf sich nur auf Paare bewerben, für die er zertifiziert ist, darf sich nicht für sein eigenes Werk bewerben und darf ein Werk, für das er bereits unter Vertrag steht, nicht ohne separaten Vertrag in eine zweite Sprache übersetzen.

### 8.4 Gutachter

Das Begutachten von Übersetzungskandidaten verlangt drei Dinge gleichzeitig: ein aktives **Muttersprachzertifikat** für die bewertete Sprache, ein aktives **Gutachterzertifikat** für diese Sprache und Gutachterstellung (Vertrauensscore ≥ 70; die Stufe-2-Verteilung braucht ≥ 90). Gutachter sehen nie die Identität des Kandidaten, und Autoren sehen nie die Kommentare der Gutachter.

### 8.5 Moderator

Ein Moderator hält ein Zertifikat in **genau einer Sprache** und kann ausschließlich Fälle in ihr sehen. Moderation ist Schichtarbeit: Fälle kommen über den blinden Rat, jeder Sitz trägt eine 24-Stunden-Frist, und die **Rangstufe** eines Moderators — Stufe 1 Lehrling, Stufe 2 Vertraut, Stufe 3 Elite — wird aus der Entscheidungsgeschichte verdient, nicht aus dem Prüfungsscore.

| Regel | Wert |
|---|---|
| Rollierendes Fenster | die letzten 15 entschiedenen Fälle |
| Stufe 1 → Stufe 2 | ≥ 15 Fälle, ≥ 80% Übereinstimmung mit den Endurteilen, ≥ 80% rollierende Trefferquote, ≥ 90% pünktliche Stimmen |
| Stufe 2 → Stufe 3 | ≥ 35 Gesamtfälle mit ≥ 15 auf Stufe 2 entschiedenen, ≥ 88% Übereinstimmung, ≥ 86% rollierende Trefferquote, ≥ 95% pünktliche Stimmen |
| Abstieg aus Stufe 3 | rollierende Trefferquote unter 82% oder Gesamtübereinstimmung unter 84% (mindestens 10 Fälle auf der Stufe) |
| Abstieg aus Stufe 2 | rollierende Trefferquote unter 75% oder Gesamtübereinstimmung unter 76% (mindestens 10 Fälle auf der Stufe) |
| Neue Herausforderung nach Abstieg | 7 Tage |
| Ruhezeiten | 14 Tage nach einem Regelverstoß, 30 Tage nach einem Abstieg, vor dem Wiederaufstieg |
| Auto-Pause | 24 Stunden, wenn Schichtfristen wiederholt verpasst werden |

Die Stufengewichte (1,000 / 1,250 / 1,500‰) bemessen die Belohnungsaufteilung in Abschnitt 6.6 und die Ratssitzbesetzung in Abschnitt 6.5. Interessenkonflikte pausieren Ränge automatisch: Ein Autoren- oder Übersetzer-Abzeichen sperrt Moderationspflichten, bis die Rolle geklärt ist.

### 8.6 Prüfungsparameter

| Nachweis | Struktur | Bestehen | Sonderregeln |
|---|---|---|---|
| Muttersprache | 12 Fragen / 3 gewichtete Gruppen | 80 | mindestens 90 s; 72 h Rücktritts-Abklingzeit; schaltet die Gutachterprüfung frei |
| Übersetzer (pro geordnetem Paar) | 13 Fragen: NOVEL ×5, COMIC ×5, Richtlinien ×3; Gewichte 35/35/30; 7/7/10 Punkte | 80 | kritische Kategorien (Richtung, Identität, Interessenkonflikt, Münze) lassen durchfallen ungeachtet der Summe; Zustände `NOT_STARTED`, `PENDING_REVIEW`, `ACTIVE` |
| Gutachter | 12 Fragen: 3/5/4; Gewichte 30/40/30 | 80 | verlangt das Muttersprachzertifikat für dieselbe Sprache; mindestens 90 s; 72 h Abklingzeit |
| Moderator | 12 Fragen: Regeln ×5, Ökonomie ×5, Rubrik ×2; Gewichte 35/35/30; 7/7/15 Punkte; 45-Minuten-Limit | 80 | kritische Fragen berücksichtigt; mindestens 90 s; 72 h Abklingzeit; **eine Sprache pro Zertifikat**; Zensus für die Sprach-Schwelle |

Jede Prüfung ist kostenlos. Keine Prüfung zahlt INK, und keine Prüfung kann gekauft werden. Ein misslungener Versuch wartet auf seine Abklingzeit statt auf eine Zahlung.

### 8.7 Trennung von Abzeichen und Rollen

Abzeichen beschreiben Aktivität; Zertifikate beschreiben nachgewiesene Fähigkeit; Stufen beschreiben Prüfer-Zuverlässigkeit. Sie sind drei verschiedene Systeme, und keines von ihnen kann gekauft werden. Ein Autoren-Abzeichen macht ein Konto nicht zum Moderator, der Rang Moderator-Stufe 3 nicht zum Gutachter, und ein Übersetzerzertifikat berechtigt nicht zur Begutachtung.

---

## 9. Fahrplan

Der Fahrplan ist als verifizierbare Stufen geschrieben, nicht als Funktionslisten. Jede Stufe benennt, was wahr sein muss, bevor die nächste beginnt.

### Stufe 0 — Fundament (im Demo-Client abgeschlossen)

Inhaltsmodell für `NOVEL` und `COMIC`; Kapitelpreise; Guthaben mit verfügbaren und gesperrten Bereichen; Doppelbuchungs-Hauptbuch mit Idempotenzschlüsseln; fester Kurs 100 INK = 1 Pi; zwölfsprachige Oberfläche; Profil, Einstellungen und dieses Whitepaper.

**Erreicht, wenn:** jede Guthabenänderung eine ausgeglichene Hauptbuchtransaktion ist, Wiederholungen nie eine Transaktion verdoppeln, und kein Bildschirm dazu gebracht werden kann, ein Guthaben anzuzeigen, das das Hauptbuch nicht enthält.

### Stufe 1 — Lesen (im Demo-Client abgeschlossen)

Entdecken, Suche, Filter, Werkseiten, Kapitel-Leser, Bibliothek, Lesefortschritt, Schrift- und Layout-Einstellungen, Wasserzeichnen und Kopierschutz, übersetzte Ausgaben mit eigenen Berechtigungen.

**Erreicht, wenn:** Ein Leser von Entdecken zu einem bezahlten Kapitel gelangen, es freischalten, es nach der Freischaltung offline lesen kann, und denselben Fortschritt auf einem zweiten Gerät sieht.

### Stufe 2 — Ökonomie (im Demo-Client abgeschlossen, gehostete Abwicklung ausstehend)

Geschichtentreuhand, Übersetzungs-Bewerbungskabutionen, 90-Tage-Erlössperre, 90 / 1 / 9-Zuteilung, Übersetzungsaufteilungen, Trinkgelder, Einladungsprovision, Einspruchskabution, Bewertungspools und Verstoßaufteilung.

**Erreicht, wenn:** Ein simuliertes Jahr aus Freischaltungen, Erstattungen, Rückholungen, Aufteilungen und Rundungen ein Hauptbuch erzeugt, das bis auf den Cent gegen eine unabhängige Abgleichdatei ausgeglichen ist.

### Stufe 3 — Prüfung und Vertrauen (überwiegend im Demo-Client abgeschlossen)

Meldezentrum mit der 20-Moderator-Zensus-Schwelle, Warteschlange, blinder Rat mit 24-Stunden-Schichten und 48-Stunden-Abstimmungstrichter, stufengewichtete Abrechnung, Einsprüche, der Übersetzungs-Meldeablauf mit dem 72-Stunden-Antortschritt des Übersetzers, das Bewertungszentrum mit 10-Tage-anonymen Sitzungen, die Moderator-Rangtreppen, Autorenverwarnung und Vertragsbeendigung, und ein Prüfprotokoll für jede privilegierte Aktion.

**Erreicht, wenn:** Ein vollständiger Verstoßfall — Meldung, Zensus-Aktivierung, Quorum, Stimmen, Urteil, Einspruch, Erstattung, Aufteilung und Abgleich — in der Oberfläche von Anfang bis Ende durchgespielt und allein aus dem Prüfprotokoll rekonstruiert werden kann.

### Stufe 4 — Öffentliche V1 (gehostet)

Echte Pi-Abwicklung mit verifizierten Einzahlungen und gewarteten Auszahlungen, KYC für Auszahlungen, gehostete API und Inhaltespeicher, CDN-Auslieferung mit signierten Links, Push-Benachrichtigungen, Betriebs-Dashboards, Sicherung und punktuelle Wiederherstellung, veröffentlichte Nutzungsbedingungen und Datenschutzerklärung, rechtsordnungsbezogene Prüfung des INK-Modells.

**Erreicht, wenn:** Ein Leser Pi einzahlen, ein Kapitel freischalten und lesen kann, und ein Autor freigegebene Erlöse abheben kann, wobei jeder Schritt gegen den Pi-Tresor und den Bank- oder Börsenauszug abgeglichen wird.

### Stufe 5 — Skalierung

Trennung des Suchdienstes, Lese-Replikate, Edge-Caching für populäre Kapitel, Partition der Zugriffsprotokolle, Sammel-Auszahlungen, erweiterte Sprach-Qualitätssicherung, Moderationsbesetzung pro Sprache (die Zensus-Schwelle macht unterbesetzte Sprachen mit Design sichtbar), und das NFT-Programm nur, wenn die rechtliche und produktseitige Prüfung aus Abschnitt 7.6 abgeschlossen ist.

**Erreicht, wenn:** Die Plattform ihre Latenz- und Abgleichziele unter Dauerlast hält, in jeder festen Sprache, ohne einen einzigen neuen Ausgabeweg für INK hinzuzufügen.

---

## 10. Sicherheit, Compliance und Risiken

### 10.1 Integrität des Hauptbuchs

Guthaben werden aus einem nur anhängenden Hauptbuch abgeleitet, nie als veränderliche Zahl gespeichert. Jede Operation trägt einen Idempotenzschlüssel, und die Datenbank lehnt jede Transaktion ab, deren Buchungen sich nicht zu null summieren. Auszahlungen werden gewartet, signiert und gegen den Pi-Tresor abgeglichen. Ein täglicher Abgleich vergleicht Hauptbuchsummen, Tresorsummen und Gateway-Auszüge; eine Differenz ruft einen Betreiber und sperrt Auszahlungen, bis sie behoben ist.

### 10.2 Pi-Verwahrung und Abwicklung

Einzahlungen verlangen eine bestätigte On-Chain-Übertragung, die zur Kontoreferenz passt. Auszahlungen verlangen ein verifiziertes Ziel, ein signiertes Gesuch und, oberhalb einer Schwelle, eine zweite Freigabe. Die Gebühr von 0.01 Pi deckt die Netzwerkkosten und wird in Pi gebucht. INKBAY verleiht, besichert oder investiert das Pi der Kunden nicht; der Tresor hält es, um ausstehendes INK eins zu eins zum festen Kurs zu decken.

### 10.3 Inhaltsschutz

Kapitel werden Seite für Seite über kurzlebige signierte Links ausgeliefert, die an Konto und Sitzung des Lesers gebunden sind. Kopierschutz, sitzungsbezogene Wasserzeichen und Zugriffsprotokolle unterstützen die forensische Verfolgung geleakter Kopien. Berechtigungen werden serverseitig für jede Seite geprüft, deshalb gewährt das Verbergen einer Client-Steuerung nie Zugang.

### 10.4 Integrität der Moderation

Moderatoren- und Gutachter-Identitäten sind verschleiert; sogar das Melder-Roster für Moderatoren zeigt nur `Anonymous #N`-Kennzeichnungen. Räte sind blind: Die Zusammensetzung bleibt verborgen, solange Stimmen offen sind, und Sitze werden automatisch neu zugewiesen, wenn Schichten verpasst werden. Kautions machen falsches Abstimmen teuer. Autoren, Übersetzer und Melder sind von Fällen ausgeschlossen, in denen sie ein Interesse haben. Jedes Urteil, jede Stimme, jede Verlängerung, jede Neubewertung, jede Entfernung und jeder Einspruch wird in ein Prüfprotokoll geschrieben, das von den Personen, über die es aussagt, nicht geändert werden kann.

### 10.5 Wirtschaftliche Risiken

- **Kursrisiko.** Die Bindung 100 INK = 1 Pi ist eine Produktregel, kein Marktpreis. Wenn Pi selbst an Wert verliert, verliert INK denselben Wert.
- **Liquiditätsrisiko.** Auszahlungen hängen vom Tresor und von den Pi-Netzwerkbedingungen ab. Warteschlangen können sich bei Engpässen verlängern.
- **Erstattungsunterdeckung.** Ein verspäteter Verstoß kann die noch zurückgewinnbaren Mittel übersteigen. Die Unterdeckung wird eine verfolgte Schuld, kein sofortiges Geld.
- **Konzentration.** Wenige große Staker können die Boost-Bestenliste dominieren; deshalb veröffentlicht die Bestenliste rohen Einsatz und Leseaktivität neben dem Score.
- **Nachfragerisiko.** Wenn Leser keine Kapitel freischalten, verdienen Urheber nichts. Es gibt keinen Zuschuss, der das verbirgt.
- **Zensusrisiko.** Eine Sprache mit weniger als 20 zertifizierten Moderatoren häuft wartende Fälle an, statt sie zu entscheiden. Der Rückstau ist mit Design sichtbar; Gewinnung von Moderatoren ist der einzige Hebel.

### 10.6 Sprach- und KI-Risiken

Die KI-Übersetzung der Oberfläche kann Terminologie falsch übersetzen, weshalb die zwölf festen Sprachen vollständig übersetzt sind, KI-Sprachen einen Hinweis tragen, fehlende Schlüssel auf Englisch zurückfallen, und dieses Whitepaper festhält, dass der englische Text maßgeblich ist. Maschinenübersetzung von Inhalten wird in der Übersetzer- und Gutachterbewertung ausdrücklich bestraft; sie ist kein Ersatz für einen zertifizierten Übersetzer.

### 10.7 Regulatorisches Risiko und Plattformrisiko

Das INK-Modell kann in verschiedenen Rechtsordnungen unterschiedlich behandelt werden, und Pi selbst unterliegt seiner eigenen regulatorischen Stellung. Deshalb: INKBAY hält INK außerhalb dokumentierter Flüsse nicht übertragbar, zahlt keine Rendite, verkauft kein Token, veröffentlicht keine Gewinnerwartung, verlangt KYC für Auszahlungen, führt Aufzeichnungen für Prüfungen und prüft jeden Markt vor dem Start. Der Vertrieb über Mobilplattformen kann In-App-Kaufregeln verlangen, die von direkter Pi-Abwicklung abweichen; Kanalpreise werden wo nötig gesondert veröffentlicht.

### 10.8 Betriebsrisiko

Inhaltsauslieferung, Zahlungs-Webhooks und zeitgesteuerte Jobs sind einzelne Ausfallpunkte, wenn sie unbeaufsichtigt sind. INKBAY überwacht p95-Latenz, Webhook-Fehlerrate, Job-Verzögerung und Abgleichdifferenzen; fährt Sicherungen mit punktueller Wiederherstellung; und probt die Wiederherstellung des Dienstes aus der Sicherung. Ein verspäteter Freigabe-Job ändert nie einen Betrag, nur seinen Zeitpunkt.

### 10.9 Was INKBAY nicht verspricht

INKBAY verspricht nicht, dass INK im Wert steigt, dass Pi seinen Wert hält, dass ein Werk verdient, dass eine Übersetzung ausgewählt wird, dass ein Einspruch gelingt oder dass ein NFT einen Wiederverkaufswert hat. Es verspricht nur die veröffentlichten Regeln: einen festen Kurs, ein ausgeglichenes Hauptbuch, erstattbare Kautions wo ausgewiesen, verwirkbare Kautions wo ausgewiesen, und erzwungene Fristen.

---

## 11. Parameteranhang

| Parameter | Wert |
|---|---|
| Kurs | 100 INK = 1 Pi |
| Auszahlungsgebühr | 0.01 Pi |
| Rundung | Abrunden auf 0.01 INK; Rest zum Abgleichüberschuss (`RCN-*`) |
| Urheberanteil der Freischaltung | 90% |
| Einladungsprovision | 1% des Freischaltungspreises, aus der Plattformgebühr, 90-Tage-Prüfung |
| Plattformanteil | 9% netto, 10% brutto |
| Übersetzeranteil-Spanne | 10%–80% in 1-Punkt-Schritten, gesperrt nach Verpflichtung |
| Trinkgeld | 100% an den Empfänger, sofort verfügbar |
| Erlössperre | 90 Tage |
| Geschichtentreuhand | 1,000 INK pro Werk, 90 Tage, bei Verstoß auch laufzeitübergreifend verwirkt |
| Übersetzungs-Bewerbungskabution | 200 INK, Warteschlange 30 Tage, erstattbar bis zur Öffnung einer Sitzung |
| Bewertungs-Prüfungskabution | 2 INK je besetztem Gutachter |
| Bewertungspool | 200 + 2N INK für N besetzte Gutachter |
| Bewertungssitzung | 10 Tage, anonym, bis zu 12 Gutachter |
| Bewertungskriterien | Treue, Natürlichkeit, Anrede & Ton, keine Maschinenübersetzung (je 1–5, gleichgewichtig) |
| Bewertungskommentar | Mindestens 20 Zeichen |
| Konsensabweichung | 1.25 Punkte vom Median machen die Prüfung ungültig |
| Vertrauensboden Gutachter | 70 zum Abstimmen; 90 für die Stufe-2-Gewichtung |
| Bewertungs-Stufengewichte | 1,000‰ / 1,500‰ |
| Zensus des Meldezentrums | ≥ 20 ACTIVE einsprachige Moderatorzertifikate pro Sprache |
| Warteschlange | keine gehaltene Kaution, keine Verjährung, 14-tägige Aufstockungs-Nachfrist bei Aktivierung |
| Lesermelde-Kaution | 20 INK |
| Meldegründe | Inhaltsrichtlinien; Urheberrecht (Originalwerke); gefälschte Quelle (Web2-Quellen-Werke); Sonstiges mit ≥ 8 selbst verfassten Zeichen |
| Meldungen zur Fallöffnung | 5 verschiedene Leser in 30 Tagen (nach Aktivierung) |
| Moderator-Stimmen-Einsatz | 5 INK |
| Ratssitze | floor(40% / 30% / 10% nach Rangstufe); Rückfall floor(60% von Stufe 1) |
| Ratsschicht | 24 h je Sitz, bis zu 3 Neuzuweisungen, 7-tägige Suspendierung je Nichterscheinen (Obergrenze 30 Tage) |
| Vorzeitiger Abschluss | 100% der Sitzstimmen; Rückfall ≥ 2/3 der Sitze und ≥ 60% gültig |
| Abstimmungstrichter | ≥ 10 gültige Stimmen in 48 h, eine 48-h-Verlängerung, darunter wird der Fall mit vollen Erstattungen entfernt |
| Ratspatt | suspendiert, Kautions erstattet, nach 30 Tagen erneut meldbar |
| Gleichstand | wird als `NO_VIOLATION` gelöst |
| Moderator-Stufengewichte | 1,000 / 1,250 / 1,500‰ (rangbasiert) |
| Verstoßaufteilung | 20% zutreffende Melder, 80% zutreffende Moderatoren, aus Treuhand + Einspruch + verwirkten Kautions + verwirkten Einsätzen |
| Gewonnener Einspruch | 100% der Melder-Kautions und verwirkten Einsätze an die zutreffenden Stimmen |
| Einspruchskabution und -fenster | 100 INK, 72 Stunden |
| Übersetzungsmeldung | keine Lese-Kaution; Antwortfrist des Übersetzers 72 h; Autor-Option: verwarnen oder beenden |
| Stake-Multiplikatoren | 1.0× / 1.5× / 2.0× / 3.0× bei 60 / 90 / 180 Tagen; Laufzeiten 1–180 Tage |
| Boost Score | Gestaktes INK × Multiplikator |
| Moderatorzertifikat | eine Sprache pro Zertifikat; 12 Fragen; 72 h Abklingzeit |
| Oberflächensprachen | 12 feste, übrige KI-übersetzt mit englischem Rückfall |
| Inhaltsformate | `NOVEL`, `COMIC`; kein Audio |

---

## 12. Glossar

**INK** — die Recheneinheit innerhalb von INKBAY, fest auf 100 INK pro Pi gesetzt, nur durch Einzahlung erzeugt und nur durch Auszahlung zerstört.

**Pi** — die externe Währung, mit der INK-Einzahlungen finanziert und Auszahlungen empfangen werden.

**Novel** — ein Werk im Textformat, aufgebaut aus geordneten Textblöcken.

**Comic** — ein illustriertes Werk, aufgebaut aus geordneten Seitenbildern mit optionalen Texteinblendungen.

**Ausgabe** — eine Sprachversion eines Werks. Die Originalausgabe und jede übersetzte Ausgabe haben getrennte Kapitel, Preise und Berechtigungen.

**Berechtigung** — der protokollierte Anspruch eines Kontos, ein bestimmtes Kapitel einer bestimmten Ausgabe zu lesen.

**Treuhand** — von dem System im Namen eines Teilnehmers für einen definierten Zeitraum und Bedingung gehaltenes INK, wie die Geschichtentreuhand von 1,000 INK oder die Übersetzungskaution von 200 INK.

**Behälter** — ein benannter Bereich des gesperrten Guthabens, wie `translation_90d`, `story_deposit_90d`, `review_stake` oder `stake_ink`.

**Zensus** — die Zahl der ACTIVE einsprachigen Moderatorzertifikate einer Sprache; 20 ist die Schwelle, ab der das Meldezentrum dieser Sprache Fälle öffnen darf.

**Warteschlange** — die Sammelstufe für gültige Meldungen in einer Sprache unter dem Zensus: keine erhobenen Kautions, keine Verjährung, aktiviert durch das nächste qualifizierte Ereignis.

**Blinder Rat** — das Moderatorengremium für einen Fall, nach Rangstufe besetzt ohne Offenlegung der Zusammensetzung, jeder Sitz an eine 24-Stunden-Schicht gebunden.

**Schicht ("My shift")** — das 24-Stunden-Abstimmungsfenster eines Ratssitzes; wer sie verpasst, lässt den Sitz neu zuweisen und suspendiert ihn für künftige Planung.

**Aufteilung** — die veröffentlichte Teilung des Urheberanteils einer übersetzten Ausgabe zwischen Autor und Übersetzer.

**`split_unset`** — der Zustand, der die Freischaltung blockiert, wenn eine übersetzte Ausgabe keinen Vertrag mit veröffentlichter Aufteilung hat.

**Rückholung** — die Umkehrung einer freigegebenen oder gesperrten Zahlung nach einem bestätigten Verstoß, einschließlich anteiliger Erstattungen, wenn die Sperre bereits abgelaufen ist.

**Abgleichüberschuss** — das Konto, das abgerundete Reste empfängt, gekennzeichnet mit einem `RCN-`-Fallcode (`RCN-RV-` für Bewertungssitzungen).

**Rangstufe** — die Zuverlässigkeitsstufe eines Moderators (Lehrling, Vertraut, Elite), verdient aus Schicht-Treffsicherheit und Pünktlichkeit; sie bemisst Ratssitze und Belohnungsgewichte.

**Gutachterstufe** — die entsprechende Stufe in Bewertungssitzungen zur Verpflichtung, abgeleitet aus dem Vertrauensscore; sie gewichtet die (200 + 2N)-Ausschüttung.

**Boost Score** — gestaktes INK mal dem Laufzeitmultiplikator; nur ein Ranking-Signal.

**Muttersprachler-Gutachter** — ein Konto mit einem Muttersprachzertifikat plus einem Gutachterzertifikat für dieselbe Sprache.

**Feste Sprache** — eine der zwölf vollständig übersetzten Oberflächensprachen: `en`, `vi`, `zh`, `ja`, `ko`, `es`, `fr`, `de`, `pt`, `ru`, `id`, `th`.

---

*Dieses Dokument ist Version 2.0. Jede Änderung an einem Satz, einer Kaution, einer Frist, einem Schwellenwert oder einer Verteilung wird als neue Version veröffentlicht, mit dem Datum des Inkrafttretens und den betroffenen Transaktionstypen des Hauptbuchs.*
