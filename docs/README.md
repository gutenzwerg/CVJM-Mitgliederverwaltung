# CVJM-Mitgliederverwaltung

Eine freie Mitgliederverwaltung für CVJM und andere kleinere Vereine auf Basis von LibreOffice Base mit eingebetteter Firebird-Datenbank.

Die Anwendung entstand aus der praktischen Vereinsarbeit des CVJM Forchheim. Sie soll insbesondere ehrenamtlich geführten Vereinen ermöglichen, ihre Mitgliederdaten eigenständig zu verwalten, Mitgliedsbeiträge zu berechnen und SEPA-Lastschriften vorzubereiten – ohne kostenpflichtige Spezialsoftware und ohne Abhängigkeit von einem externen Anbieter.

## Funktionsumfang

- Verwaltung aktueller und ehemaliger Mitglieder einschließlich Kontaktdaten, Eintritts- und Austrittsdatum.
- Verwaltung von Bankverbindungen, auch für mehrere Mitglieder mit einem gemeinsamen Zahlungspflichtigen (meistens Familien).
- Berechnung des Alters zu einem frei wählbaren Stichtag.
- Aktualisierung der jährlichen Mitgliedsbeiträge anhand einer konfigurierbaren Altersstaffel.
- Individuelle Sonderbeiträge, beispielsweise Familienbeiträge oder abweichende Beiträge für Erwerbstätige.
- Erstellung einer SEPA-Lastschriftdatei im XML-Format zur Übergabe an eine Banking-Anwendung.
- Abfragen und druckbare Berichte für Mitgliederlisten, tätige Mitglieder, Adresslisten und Gäste der Jahreshauptversammlung; außerdem eine SEPA-Liste und eine Unterschriftenliste.
- Zusammenstellung von Adressdaten für Rund- und Serienbriefe einschließlich des Freundeskreises des Vereins.
- Unterscheidung von tätigen Mitgliedern und normalen Vereinsmitgliedern.

## Voraussetzungen

Benötigt wird eine aktuelle Desktop-Version von LibreOffice mit der Komponente Base und Unterstützung für eingebettete Firebird-Datenbanken, die normalerweise mit LibreOffice mitgeliefert wird. Die Makros sind in LibreOffice Basic geschrieben. Ein eigener Datenbankserver, eine Registrierung der Datenbank in LibreOffice oder eine zusätzliche Vereinsverwaltungssoftware sind nicht erforderlich.

Die Anwendung wurde unter Linux entwickelt. Andere Betriebssysteme mit LibreOffice Base sollten grundsätzlich funktionieren. Anpassungen sind ausdrücklich erwünscht, am liebsten hier über GitHub, so dass auch andere CVJMs davon profitieren können.

## Einstieg

Es sind zwei Varianten vorgesehen:

| Datei | Inhalt |
| --- | --- |
| `Mitgliederverwaltung_Leer.odb` | Leere Datenbank für den eigenen Verein |
| `Mitgliederverwaltung_Demo.odb` | Datenbank mit fiktiven Beispieldaten zum Kennenlernen und Erproben |
| `CVJMlogo.svg` | Austauschbare Vektorgrafik für die Berichte; im selben Verzeichnis wie die ODB-Dateien ablegen |

1. Laden Sie die gewünschte ODB-Datei und `CVJMlogo.svg` herunter und speichern Sie beide im selben Ordner.
2. Öffnen Sie die Datei mit LibreOffice Base.
3. Prüfen Sie die Herkunft der Datei und den Makrocode. Erlauben Sie anschließend die Ausführung der Makros, beispielsweise über einen vertrauenswürdigen Speicherort. Eine generelle Herabsetzung der Makrosicherheit ist nicht erforderlich.
4. Machen Sie sich zunächst anhand der Demo-Version mit den Formularen und Funktionen vertraut.
5. Passen Sie für den produktiven Einsatz die vereinsbezogenen Einstellungen an.

**Achtung:** Die Demo-Daten sind frei erfunden. Die Bankdaten haben passende mathematische Prüfziffern bzw. eine plausible Zeichenstruktur, sind aber fiktiv und nicht für den Bankverkehr bestimmt. Eine daraus erzeugte Lastschriftdatei darf nicht bei einer Bank eingereicht werden.

## Anpassung an den eigenen Verein

Öffnen Sie im Base-Hauptfenster unter **Tabellen** die Tabelle `Vereinsdaten`. Bearbeiten Sie ausschließlich die Spalte `Wert` der 19 vorhandenen Parameter. Speichern Sie die Änderungen und schließen und öffnen Sie das SEPA-Formular erneut. Die Vereinsdaten werden beim Laden des Formulars einmal gelesen. Eine Änderung des Basic-Codes ist nicht erforderlich.

| Parameter | Bedeutung |
| --- | --- |
| `VEREINSNAME` | Offizieller Vereinsname |
| `IBAN`, `BIC` | Bankverbindung des Vereins |
| `GLAEUBIGER_ID` | Deutsche SEPA-Gläubiger-Identifikationsnummer |
| `SEPA_UMSTELLUNG` | Datum der wirksamen Umstellung früherer Mandate (JJJJ-MM-TT) |
| `EINZUGSTAG`, `EINZUGSMONAT` | Regelmäßiger jährlicher Einzugstermin für den Hinweis auf den nächsten Einzug |
| `VERWENDUNGSZWECK` | Bezeichnung des Mitgliedsbeitrags |
| `BEITRAG_1` bis `BEITRAG_6` | Jährliche Standardbeiträge in ganzen Euro |
| `ALTERSGRENZE_2` bis `ALTERSGRENZE_6` | Mindestalter für die jeweilige Beitragsstufe |

Die Platzhalter für die Vereinsbankdaten in der leeren Version müssen vor einem tatsächlichen Beitragseinzug ersetzt werden. Das Buchungsdatum und der Stichtag für die Altersberechnung bleiben Eingaben im SEPA-Formular. Die technische Konstante `SEPA_SEQUENZ` (RCUR) bleibt im Basic-Code.

### Beitragsordnung

Die mitgelieferte Altersstaffel orientiert sich an der Beitragsordnung des CVJM Forchheim:

| Alter | Jahresbeitrag |
| --- | ---: |
| Bis 15 Jahre | 18 € |
| 16–17 Jahre | 24 € |
| 18–26 Jahre | 28 € |
| Ab 27 Jahren | 48 € |

Bis zu sechs Beitragsstufen sind möglich. Eine Altersgrenze von `0` deaktiviert die betreffende zusätzliche Stufe. Aktive Altersgrenzen müssen aufsteigend sein. Werden alle zusätzlichen Stufen deaktiviert, gilt ein einheitlicher Beitrag (`BEITRAG_1`).

Die Altersstaffel berücksichtigt bei jungen Erwachsenen standardmäßig den Beitrag für Nichtverdiener. Abweichende Beiträge für Erwerbstätige und Familienbeiträge werden individuell eingetragen und durch das Feld `Sonderbeitrag` gekennzeichnet. Bei einem Familienbeitrag wird der Gesamtbetrag einem Familienmitglied zugeordnet; die übrigen über diesen Beitrag erfassten Mitglieder erhalten einen Sonderbeitrag von 0 €. Solche Einträge werden bei der automatischen Beitragsaktualisierung nicht überschrieben.

### Berichte und eigenes Vereinslogo

Im Bereich **Berichte** stehen druckbare Listen zur Verfügung. Für den LibreOffice Report Builder kann eine eingerichtete Java-Laufzeitumgebung (JRE) erforderlich sein.

Die Berichte verwenden das Logo als externe SVG-Vektorgrafik. Ersetzen Sie die mitgelieferte Datei `CVJMlogo.svg` durch Ihr eigenes SVG-Logo. Dateiname (einschließlich Groß- und Kleinschreibung) und Speicherort neben der ODB-Datei müssen gleich bleiben. Eine Bearbeitung der Berichte, der Tabelle `Vereinsdaten` oder der Makros ist nicht erforderlich.

Beim Öffnen eines Berichts kann LibreOffice nach der Freigabe bzw. Aktualisierung externer Verknüpfungen fragen. Bestätigen Sie diese bei einer vertrauenswürdigen Datei, damit das Logo angezeigt wird. Beim Kopieren, Sichern oder Verschieben der Datenbank die SVG-Datei mitnehmen. Berichte, die keine Datensätze liefern, können in der leeren Version ohne Anzeige bleiben.

## Jährlicher Beitragseinzug

Die drei Funktionen zur Altersberechnung, Beitragsaktualisierung und SEPA-Erzeugung werden bewusst unabhängig voneinander ausgelöst.

1. Sicherungskopie der geschlossenen ODB-Datei erstellen.
2. Stichtag festlegen und das Alter aktualisieren.
3. Standardbeiträge aktualisieren.
4. Sonderbeiträge, Familienbeiträge, Mitgliedsstatus und Bankverbindungen überprüfen.
5. Vereinsdaten in der Tabelle prüfen; nach Änderungen Formular neu öffnen. Buchungsdatum im SEPA-Formular eingeben.
6. SEPA-Datei erzeugen und in die Banking-Anwendung importieren.
7. Anzahl der Lastschriften, Einzelbeträge und Gesamtsumme kontrollieren, bevor der Auftrag freigegeben wird.

Die automatische Beitragsaktualisierung erfasst nur aktuelle Mitglieder mit bekanntem Alter und ausdrücklich deaktiviertem Sonderbeitrag. Die SEPA-Abfrage berücksichtigt aktuelle Mitglieder mit Zahlungsart `s`, zugeordneter Bankverbindung und positivem Beitrag.

### SEPA-Mandate und Dateiformat

Als Mandatsreferenz dient die Mitgliedsnummer. Als Mandatsdatum wird das im Feld `Eintritt` gespeicherte Datum des Mitgliedsantrags verwendet. Voraussetzung ist, dass das Lastschriftmandat zusammen mit dem Mitgliedsantrag erteilt wurde. Bei früher eingetretenen Mitgliedern wird frühestens das konfigurierte SEPA-Umstellungsdatum verwendet, sofern die früheren Einzugsermächtigungen wirksam umgestellt wurden.

Abweichende oder später erteilte Mandate werden derzeit nicht gesondert verwaltet. Der Verein ist dafür verantwortlich, dass gültige Mandate vorliegen und die erzeugten Angaben mit diesen übereinstimmen.

Die Anwendung erzeugt derzeit SEPA-Basislastschriften im Format `pain.008.001.02`. Die Akzeptanz dieses älteren Formats ist vor dem produktiven Einsatz mit der jeweiligen Banking-Anwendung bzw. Bank zu prüfen. Die Vereins-IBAN, deutsche Gläubiger-ID und BIC werden vor dem Export formal geprüft; ungültige Vereinsbankdaten verhindern die Erzeugung. Die IBAN-Prüfung der Zahlungspflichtigen prüft Länge und Prüfsumme; bei ungültigen IBANs wird gewarnt, die Dateierzeugung aber nicht grundsätzlich unterbunden. Eine gültige Prüfsumme garantiert nicht, dass ein Konto existiert.

Die Anwendung übermittelt selbst keine Lastschriften an die Bank und führt keine Zahlungshistorie oder Buchhaltung.

## Datenbankstruktur

| Tabelle | Aufgabe |
| --- | --- |
| `Stammdaten` | Zentrale Mitgliederdaten |
| `Bankverbindungen` | Kontodaten der Zahlungspflichtigen; Zuordnung über `ZahlerId` |
| `StammdatenT` | Hilfstabelle für eine temporäre Kopie der Stammdaten vor Änderungen |
| `MitgliederFreundeBrief` | Adressdaten für Rund- und Serienbriefe, einschließlich Personen außerhalb der Mitgliedschaft |
| `Vereinsdaten` | 19 Vereinsparameter einschließlich Bankdaten und Beitragsordnung |

`StammdatenT` ersetzt keine vollständige Datensicherung. Auch die übrigen Tabellen, Formulare, Abfragen und Makros müssen gesichert werden. Dazu sollte regelmäßig die gesamte geschlossene ODB-Datei kopiert werden.

## Entwicklung und Demo-Erzeugung

Die leere, anonymisierte ODB ist die Referenzversion für Änderungen an Tabellen, Abfragen, Formularen, Berichten und Makros. Aus dieser kann mit `CVJM_Demo_aus_Leer.ipynb` eine neue Demo-Version erzeugt werden. Das Notebook benötigt lokal LibreOffice mit UNO und Firebird, verändert die Vorlage nicht und überschreibt keine vorhandene Zieldatei. Alle Daten werden synthetisch erzeugt.

Die Basic-Module **Mitgliederverwaltung** (Anwendung) und **Entwicklungswerkzeuge** (optionaler Struktur-Export ohne Tabelleninhalte) sind getrennt. Das eigentliche Datenformular muss das Ereignis **Beim Laden** mit `SEPAFormularLaden` verbinden; optional **Beim Entladen** mit `SEPAFormularEntladen`. Nähere Einzelheiten zum Programmablauf und zur Formularänderung stehen in der technischen Dokumentation.

## Datenschutz und Weiterentwicklung

Die Daten bleiben bei lokaler Verwendung auf dem Rechner des Vereins. Der Verein ist für den Schutz der personenbezogenen Daten, die Zugriffsrechte und die Datensicherung verantwortlich. Produktivdatenbanken, Sicherungskopien und SEPA-Dateien mit echten Daten gehören nicht in ein öffentliches Repository.

Die Anwendung ist bewusst überschaubar gehalten. Tabellen, Abfragen, Formulare und Basic-Code können mit LibreOffice eingesehen und angepasst werden. Verbesserungsvorschläge, Fehlerberichte und Beiträge zur Weiterentwicklung sind willkommen. Bitte verwenden Sie bei Fehlermeldungen ausschließlich fiktive Daten.

## Zielsetzung und Lizenz

Diese Mitgliederverwaltung soll insbesondere kleinen Vereinen eine leistungsfähige und dauerhaft frei verfügbare Software zur Verfügung stellen.

Die Software steht unter der **GNU General Public License Version 3 (GPLv3)**. Sie darf genutzt, untersucht, verändert und nach den Bedingungen der Lizenz weitergegeben werden. Weitergegebene, von der GPL erfasste Weiterentwicklungen müssen ebenfalls unter der GPL verfügbar sein.

Weiterentwicklungen und Verbesserungen sind ausdrücklich erwünscht. Ebenso begrüße ich professionelle, auch kostenpflichtige Dienstleistungen rund um Einrichtung, Anpassung, Schulung, Wartung und Betreuung.

Mein Ziel ist, dass die Software selbst und ihre weitergegebenen Weiterentwicklungen dauerhaft frei zugänglich bleiben und möglichst vielen Vereinen zugutekommen. Die GPL erlaubt auch die entgeltliche Weitergabe der Software; sie gewährleistet dabei die entsprechenden Freiheiten der Empfänger. Maßgeblich ist der vollständige Lizenztext in der Datei `LICENSE`.

## Hinweis zum Entwicklungsstand

Die Anwendung ist aus dem praktischen Bedarf eines Vereins entstanden und wird ohne Gewährleistung im Rahmen der GPLv3 bereitgestellt. Vor dem produktiven Einsatz sind die Funktionen, insbesondere die Beitragsberechnung und der SEPA-Export, mit den eigenen Anforderungen abzugleichen und zu testen.

## Für die Zukunft

Wenn beispielsweise die SEPA-Datei nicht funktioniert, nicht gleich aufgeben, sondern hier auf GitHub melden. Die Anpassung an neuere SEPA-Formate dürfte kein größeres Problem sein. Meistens geht es nur um irgendwelche kleinen, einfachen Einträge. Auf die schnelle können sich Geübte auch damit helfen, die SEPA-Datei mit einem Editor selbst zu verändern.
