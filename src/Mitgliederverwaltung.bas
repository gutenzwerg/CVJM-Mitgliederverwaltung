REM  *****  BASIC  *****

' Vereinsdaten werden beim Laden des SEPA-Formulars einmal eingelesen.
' Änderungen der Tabelle gelten nach Schließen und erneutem Öffnen.
' Keine vereinsspezifischen Defaultwerte im Programmcode.
Private VereinsdatenGeladen As Boolean
Private VEREINS_NAME As String
Private VEREINS_IBAN As String
Private VEREINS_BIC As String
Private GLAEUBIGER_ID As String
Private SEPA_UMSTELLUNG As String
Private EINZUGSTAG As Integer
Private EINZUGSMONAT As Integer
Private VERWENDUNGSZWECK As String
Private BEITRAG_1 As Integer
Private ALTERSGRENZE_2 As Integer
Private BEITRAG_2 As Integer
Private ALTERSGRENZE_3 As Integer
Private BEITRAG_3 As Integer
Private ALTERSGRENZE_4 As Integer
Private BEITRAG_4 As Integer
Private ALTERSGRENZE_5 As Integer
Private BEITRAG_5 As Integer
Private ALTERSGRENZE_6 As Integer
Private BEITRAG_6 As Integer

' Technische Programmkonstante.
Private Const SEPA_SEQUENZ As String = "RCUR"

' Familienbeiträge und abweichende Beiträge als Sonderbeitrag setzen.
' Eintritt = Mitgliedsantragsdatum samt Lastschriftmandat.
' Vor SEPA_UMSTELLUNG gilt das Datum der wirksamen Umstellung.
' Später separat erteilte Mandate werden nicht abgebildet.

' http://en.wikipedia.org/wiki/International_Bank_Account_Number
Private Const IbanCountryLengths As String = "AL28AD24AT20AZ28BH22BE16BA20BR29BG22CR21HR21CY28CZ24DK18DO28EE20FO18" & _
                                             "FI18FR27GE22DE22GI23GR27GL18GT28HU28IS26IE22IL23IT27KZ20KW30LV21LB28" & _
                                             "LI21LT20LU20MK19MT31MR27MU30MC27MD24ME22NL18NO15PK24PS29PL28PT25RO24" & _
                                             "SM27SA24RS22SK24SI19ES24SE24CH21TN24TR26AE23GB22VG24QA29"

Type TLastschrift
    MitgliedsNr As String
    Vorname As String
    Nachname As String
    BIC As String
    IBAN As String
    Kontoinhaber As String
    Hoehe As String
End Type

Sub Main
    Dim Form As Object
    Dim Buchungsdatum As String
    Dim oFilePicker As Object, nResult As Integer

    If Not VereinsdatenVerfuegbar() Then Exit Sub
    If Not VereinsbankdatenPlausibel() Then Exit Sub
    Form = GetForm()
    Buchungsdatum = Form.getByName("Buchungsdatum").Text

    If MsgBox("SEPA-Datei erzeugen für:" & Chr(10) & VEREINS_NAME & Chr(10) & _
        "IBAN: " & VEREINS_IBAN & Chr(10) & "BIC: " & VEREINS_BIC & Chr(10) & _
        "Buchungsdatum: " & Buchungsdatum, 36, "SEPA") <> 6 Then Exit Sub

    oFilePicker = createUnoService("com.sun.star.ui.dialogs.FilePicker")
    oFilePicker.Initialize(Array(com.sun.star.ui.dialogs.TemplateDescription.FILESAVE_SIMPLE))
    oFilePicker.appendFilter("XML","*.xml")
    nResult = oFilePicker.execute
    If nResult <> 0 Then
        xml(VEREINS_NAME, VEREINS_IBAN, VEREINS_BIC, Buchungsdatum, oFilePicker.Files(0))
    End If
End Sub

Private Function ValidateIbanCountryLength(CountryCode As String, IbanLength As Integer) As Boolean
    Dim i As Integer
    For i = 0 To Len(IbanCountryLengths) / 4 - 1
        If Mid(IbanCountryLengths, i * 4 + 1, 2) = CountryCode And _
                    CInt(Mid(IbanCountryLengths, i * 4 + 3, 2)) = IbanLength Then
            ValidateIbanCountryLength = True
            Exit Function
        End If
    Next i
    ValidateIbanCountryLength = False
End Function

Private Function Mod97(Num As String) As Integer
    Dim lngTemp As Long
    Dim strTemp As String

    Do While Val(Num) >= 97
        If Len(Num) > 5 Then
            strTemp = Left(Num, 5)
            Num = Right(Num, Len(Num) - 5)
        Else
            strTemp = Num
            Num = ""
        End If
        lngTemp = CLng(strTemp)
        lngTemp = lngTemp Mod 97
        strTemp = CStr(lngTemp)
        Num = strTemp & Num
    Loop
    Mod97 = CInt(Num)
End Function

Public Function ValidateIban(IBAN As String) As Boolean
    Dim strIban As String
    Dim i As Integer

    strIban = UCase(IBAN)
    ' Remove spaces
    strIban = Replace(strIban, " ", "")

    ' Check if IBAN contains only uppercase characters and numbers
    For i = 1 To Len(strIban)
        If Not ((Asc(Mid(strIban, i, 1)) <= Asc("9") And Asc(Mid(strIban, i, 1)) >= Asc("0")) Or _
                (Asc(Mid(strIban, i, 1)) <= Asc("Z") And Asc(Mid(strIban, i, 1)) >= Asc("A"))) Then
            ValidateIban = False
            Exit Function
        End If
    Next i

    ' Check if length of IBAN equals expected length for country
    If Not ValidateIbanCountryLength(Left(strIban, 2), Len(strIban)) Then
        ValidateIban = False
        Exit Function
    End If

    ' Rearrange
    strIban = Right(strIban, Len(strIban) - 4) & Left(strIban, 4)

    ' Replace characters
    For i = 0 To 25
        strIban = Replace(strIban, Chr(i + Asc("A")), i + 10)
    Next i

    ' Check remainder
    ValidateIban = Mod97(strIban) = 1
End Function

Sub xml(ByVal Vereinsname, ByVal IBAN, ByVal BIC, ByVal Buchungsdatum, ByVal Dateiname)
    REM SEPA-XML aus gespeicherter Base-Abfrage erzeugen
    Dim Stmt As Object
    DIM Sql AS STRING
    Dim Fehlertext As String
    Dim Abfrageergebnis As Object, oArchivo As Object
    Dim MandatStmt As Object, MandatRS As Object
    Dim Eintritt As New com.sun.star.util.Date
    Dim Mandatsdatum As String, Einzug As Date, NaechsterEinzug As Date
    On Error GoTo Fehler
    If Not VereinsdatenVerfuegbar() Then Exit Sub
    If Not VereinsbankdatenPlausibel() Then Exit Sub
    Vereinsname = VEREINS_NAME
    IBAN = VEREINS_IBAN
    BIC = VEREINS_BIC
    Einzug = CDate(Buchungsdatum)
    NaechsterEinzug = DateSerial(Year(Einzug) + 1, EINZUGSMONAT, EINZUGSTAG)
    If Month(NaechsterEinzug) <> EINZUGSMONAT Or Day(NaechsterEinzug) <> EINZUGSTAG Then
        MsgBox "Ungueltiger regulaerer Einzugstermin.", 16
        Exit Sub
    End If
    Stmt = GetStatement()
    MandatStmt = GetPreparedStatement("SELECT [Eintritt] FROM [Stammdaten] WHERE [MitgliedsNr] = ?")

    sRuta = ConvertToURL(Dateiname)
    oXmlDom = createUnoService( "com.sun.star.xml.dom.DocumentBuilder" )
    oSFile = createUnoService( "com.sun.star.ucb.SimpleFileAccess" )

    oDoc = oXmlDom.newDocument()
    Document = oDoc.createElement( "Document" )
    Document.setAttribute("xmlns","urn:iso:std:iso:20022:tech:xsd:pain.008.001.02")
    Document.setAttribute("xmlns:xsi","http://www.w3.org/2001/XMLSchema-instance")
    Document.setAttribute("xsi:schemaLocation","urn:iso:std:iso:20022:tech:xsd:pain.008.001.02 pain.008.001.02.xsd")
    oDoc.appendChild( Document )

    CstmrDrctDbtInitn = addNode(oDoc, Document, "CstmrDrctDbtInitn")

    Sql = "SELECT Count([MitgliedsNr]), Sum([Beitrag]) FROM [SEPA]"
    Abfrageergebnis = Stmt.executeQuery(SQLFormat(Sql))
    Abfrageergebnis.next
    Dim Anzahl As String, KontrolSumme As String
    Anzahl = Abfrageergebnis.getString(1)
    KontrolSumme = Abfrageergebnis.getString(2)
    Abfrageergebnis.close()

    Dim id
    id = "CVJM-BASE-" + Format(Now, "yyyyMMddhhmmss")
    'Anfang Kopf GrpHdr
    GrpHdr = addNode(oDoc, CstmrDrctDbtInitn, "GrpHdr")
        addNodeWithText(oDoc, GrpHdr, "MsgId", id)
        addNodeWithText(oDoc, GrpHdr, "CreDtTm", Format(Now, "yyyy-MM-ddThh:mm:ss")) 'Datum und Zeit der Generierung in ISO 2008-07-21T08:35:30
        addNodeWithText(oDoc, GrpHdr, "NbOfTxs", Anzahl) 'Anzahl Transaktionen
        addNodeWithText(oDoc, GrpHdr, "CtrlSum", KontrolSumme) 'Control Summe
        InitgPty = addNode(oDoc, GrpHdr, "InitgPty")
            addNodeWithText(oDoc, InitgPty, "Nm", Vereinsname) ' Partei Information
    'Ende Kopf GrpHdr

    'Anfang Kopf PmtInf
    PmtInf = addNode(oDoc, CstmrDrctDbtInitn, "PmtInf")
        addNodeWithText(oDoc, PmtInf, "PmtInfId", id)
        addNodeWithText(oDoc, PmtInf, "PmtMtd", "DD")
        addNodeWithText(oDoc, PmtInf, "BtchBookg", "true")
        addNodeWithText(oDoc, PmtInf, "NbOfTxs", Anzahl)
        addNodeWithText(oDoc, PmtInf, "CtrlSum", KontrolSumme)
        PmtTpInf = addNode(oDoc, PmtInf, "PmtTpInf")
            SvcLvl = addNode(oDoc, PmtTpInf, "SvcLvl")
            addNodeWithText(oDoc, SvcLvl, "Cd", "SEPA")
            LclInstrm = addNode(oDoc, PmtTpInf, "LclInstrm")
                addNodeWithText(oDoc, LclInstrm, "Cd", "CORE")
            addNodeWithText(oDoc, PmtTpInf, "SeqTp", SEPA_SEQUENZ)
        addNodeWithText(oDoc, PmtInf, "ReqdColltnDt", Format(Einzug, "yyyy-MM-dd"))
        Cdtr = addNode(oDoc, PmtInf, "Cdtr")
            addNodeWithText(oDoc, Cdtr, "Nm", Vereinsname)
        CdtrAcct = addNode(oDoc, PmtInf, "CdtrAcct")
            Id = addNode(oDoc, CdtrAcct, "Id")
                addNodeWithText(oDoc, Id, "IBAN", IBAN)
        CdtrAgt = addNode(oDoc, PmtInf, "CdtrAgt")
            FinInstnId = addNode(oDoc, CdtrAgt, "FinInstnId")
                addNodeWithText(oDoc, FinInstnId, "BIC", BIC)
        addNodeWithText(oDoc, PmtInf, "ChrgBr", "SLEV")
    'Ende Kopf PmtInf
    Sql = "SELECT [MitgliedsNr], [Vorname], [Nachname], [BIC], [IBAN], [Kontoinhaber], [Beitrag] FROM [SEPA]"
    Abfrageergebnis = Stmt.executeQuery(SQLFormat(Sql))

    IF NOT ISNULL(Abfrageergebnis) THEN
        WHILE Abfrageergebnis.next
            Dim e As TLastschrift
            e.MitgliedsNr = Abfrageergebnis.getString(1)
            e.Vorname = Abfrageergebnis.getString(2)
            e.Nachname = Abfrageergebnis.getString(3)
            e.BIC = Abfrageergebnis.getString(4)
            e.IBAN = Abfrageergebnis.getString(5)
            e.Kontoinhaber = Abfrageergebnis.getString(6)
            e.Hoehe = Abfrageergebnis.getString(7)
            MandatStmt.setInt(1, CLng(e.MitgliedsNr))
            MandatRS = MandatStmt.executeQuery()
            If Not MandatRS.next() Then
                MsgBox "Mitglied nicht gefunden: " & e.MitgliedsNr, 16
                GoTo Abbruch
            End If
            Eintritt = MandatRS.getDate(1)
            If MandatRS.wasNull() Then
                MsgBox "Eintrittsdatum fehlt: " & e.MitgliedsNr, 16
                GoTo Abbruch
            End If
            MandatRS.close()
            Mandatsdatum = Format(DateSerial(Eintritt.Year, Eintritt.Month, Eintritt.Day), "yyyy-MM-dd")
            If Mandatsdatum < SEPA_UMSTELLUNG Then Mandatsdatum = SEPA_UMSTELLUNG
            If Mandatsdatum > Format(Einzug, "yyyy-MM-dd") Then
                MsgBox "Mandatsdatum liegt nach dem Einzug: " & e.MitgliedsNr, 16
                GoTo Abbruch
            End If
            'Überprüfung
            IF NOT ValidateIban(e.IBAN) THEN
                MsgBox "IBAN von " + e.Vorname + " " + e.Nachname + " ist nicht ok!", MB_OK + MB_ICONEXCLAMATION
            END IF
    'Anfang Überweisung PmtInf
        DrctDbtTxInf = addNode(oDoc, PmtInf, "DrctDbtTxInf")
            PmtId = addNode(oDoc, DrctDbtTxInf, "PmtId")
            addNodeWithText(oDoc, PmtId, "EndToEndId", "MitglNr-" + e.MitgliedsNr)
            InstdAmt = addNodeWithText(oDoc, DrctDbtTxInf, "InstdAmt", e.Hoehe)
            InstdAmt.setAttribute("Ccy","EUR")

            DrctDbtTx = addNode(oDoc, DrctDbtTxInf, "DrctDbtTx")
                MndtRltdInf = addNode(oDoc, DrctDbtTx, "MndtRltdInf")
                    addNodeWithText(oDoc, MndtRltdInf, "MndtId", e.MitgliedsNr)
                    addNodeWithText(oDoc, MndtRltdInf, "DtOfSgntr", Mandatsdatum)
                    addNodeWithText(oDoc, MndtRltdInf, "AmdmntInd", "false")

                CdtrSchmeId = addNode(oDoc, DrctDbtTx, "CdtrSchmeId")
                Id = addNode(oDoc, CdtrSchmeId, "Id")
                PrvtId = addNode(oDoc, Id, "PrvtId")
                Othr = addNode(oDoc, PrvtId, "Othr")
                    addNodeWithText(oDoc, Othr, "Id", GLAEUBIGER_ID)
                SchmeNm = addNode(oDoc, Othr, "SchmeNm")
                    addNodeWithText(oDoc, SchmeNm, "Prtry", "SEPA")

            DbtrAgt = addNode(oDoc, DrctDbtTxInf, "DbtrAgt")
                FinInstnId = addNode(oDoc, DbtrAgt, "FinInstnId")
                    addNodeWithText(oDoc, FinInstnId, "BIC", e.BIC)

            Dbtr = addNode(oDoc, DrctDbtTxInf, "Dbtr")
                addNodeWithText(oDoc, Dbtr, "Nm", e.Kontoinhaber)

            DbtrAcct = addNode(oDoc, DrctDbtTxInf, "DbtrAcct")
                Id = addNode(oDoc, DbtrAcct, "Id")
                    addNodeWithText(oDoc, Id, "IBAN", e.IBAN)

            UltmtDbtr = addNode(oDoc, DrctDbtTxInf, "UltmtDbtr")
                addNodeWithText(oDoc, UltmtDbtr, "Nm", e.Nachname + "," + e.Vorname)

            RmtInf = addNode(oDoc, DrctDbtTxInf, "RmtInf")
                addNodeWithText(oDoc, RmtInf, "Ustrd", e.Nachname + "," + e.Vorname + " " & VERWENDUNGSZWECK & " " & Format(Einzug, "yyyy") & ", Naechster Einzug " & Format(NaechsterEinzug, "dd.mm.yyyy"))

    'Ende Überweisung PmtInf
        WEND ' nächster Datensatz
    END IF

    Abfrageergebnis.close()
    MandatStmt.close()
    Stmt.close()

    if oSFile.exists(sRuta) then
        oSFile.kill(sRuta)
    End If

    oArchivo = oSFile.openFileWrite(sRuta)
    oDoc.setOutputStream( oArchivo )
    oDoc.start()
    oArchivo.closeOutput()
    MsgBox "SEPA Datei " + Dateiname + " wurde erstellt.", MB_ICONINFORMATION + MB_OK
    Exit Sub
Fehler:
    Fehlertext = Err & " - " & Error$
    On Error Resume Next
    Abfrageergebnis.close()
    Stmt.close()
    oArchivo.closeOutput()
    MandatRS.close()
    MandatStmt.close()
    MsgBox "Fehler bei der SEPA-Erzeugung: " & Fehlertext, 16, "Fehler"
    Exit Sub
Abbruch:
    On Error Resume Next
    MandatRS.close()
    MandatStmt.close()
    Abfrageergebnis.close()
    Stmt.close()
End Sub

Function addNode(ByRef builder, ByRef node, ByVal nodeName)

    SubNode = builder.createElement(nodeName)
    node.appendChild( SubNode )

    addNode = SubNode
End Function

Function addNodeWithText(ByRef builder, ByRef node, ByVal nodeName, ByVal nodeValue)

    SubNode = builder.createElement(nodeName)
    node.appendChild( SubNode )

    Value = builder.createTextNode(nodeValue)
    SubNode.appendChild( Value )

    addNodeWithText = SubNode
End Function

' Zentrale Zugriffsfunktionen für das geöffnete Formular
Function GetForm() As Object
    GetForm = ThisComponent.DrawPage.Forms.GetByIndex(0)
End Function

Function GetConnection() As Object
    Dim Form As Object
    Form = GetForm()
    GetConnection = Form.ActiveConnection
End Function

Function GetStatement() As Object
    Dim Conn As Object
    Conn = GetConnection()
    GetStatement = Conn.createStatement()
End Function

' SQL-Schreibkonvention: [Bezeichner] wird zu einem SQL-Bezeichner
' in doppelten Anführungszeichen. SQL-Textliterale bleiben unverändert.
' Nur für die hier verwendeten SQL-Anweisungen; kein allgemeiner SQL-Parser.
Function SQLFormat(ByVal SQL As String) As String
    Dim i As Long
    Dim Zeichen As String, Ergebnis As String
    Dim InText As Boolean, InBezeichner As Boolean, InKlammer As Boolean

    For i = 1 To Len(SQL)
        Zeichen = Mid(SQL, i, 1)
        If InText Then
            Ergebnis = Ergebnis & Zeichen
            If Zeichen = "'" Then InText = False
        ElseIf InBezeichner Then
            Ergebnis = Ergebnis & Zeichen
            If Zeichen = Chr(34) Then InBezeichner = False
        ElseIf InKlammer Then
            If Zeichen = "]" Then
                Ergebnis = Ergebnis & Chr(34)
                InKlammer = False
            ElseIf Zeichen = Chr(34) Then
                Ergebnis = Ergebnis & Chr(34) & Chr(34)
            Else
                Ergebnis = Ergebnis & Zeichen
            End If
        Else
            Select Case Zeichen
                Case "'"
                    InText = True
                    Ergebnis = Ergebnis & Zeichen
                Case Chr(34)
                    InBezeichner = True
                    Ergebnis = Ergebnis & Zeichen
                Case "["
                    InKlammer = True
                    Ergebnis = Ergebnis & Chr(34)
                Case Else
                    Ergebnis = Ergebnis & Zeichen
            End Select
        End If
    Next i
    SQLFormat = Ergebnis
End Function

Function GetPreparedStatement(ByVal SQL As String) As Object
    Dim Conn As Object
    Conn = GetConnection()
    GetPreparedStatement = Conn.prepareStatement(SQLFormat(SQL))
End Function

' Unabhängige Altersaktualisierung zum eingegebenen Stichtag
Sub AlterAktualisieren
    Dim Form As Object
    Dim Stmt As Object
    Dim Datumsfeld As Object
    Dim Stichtag As New com.sun.star.util.Date
    Dim Sql As String
    Dim Anzahl As Long

    On Error GoTo Fehler
    Form = GetForm()
    Datumsfeld = Form.getByName("datStichtag")
    If IsNull(Datumsfeld.Date) Then
        MsgBox "Bitte einen Stichtag eingeben.", 48
        Exit Sub
    End If
    Stichtag = Datumsfeld.Date
    If Stichtag.Year = 0 Then
        MsgBox "Bitte einen Stichtag eingeben.", 48
        Exit Sub
    End If

    Sql = "UPDATE [Stammdaten] [sd] " & _
          "SET [Alter] = " & _
          "DATEDIFF(YEAR, [sd].[Geburtsdatum], " & _
          "CAST(? AS DATE)) - " & _
          "CASE WHEN " & _
          "EXTRACT(MONTH FROM [sd].[Geburtsdatum]) * 100 + " & _
          "EXTRACT(DAY FROM [sd].[Geburtsdatum]) > " & _
          "EXTRACT(MONTH FROM CAST(? AS DATE)) * 100 + " & _
          "EXTRACT(DAY FROM CAST(? AS DATE)) " & _
          "THEN 1 ELSE 0 END"

    Stmt = GetPreparedStatement(Sql)
    Stmt.setDate(1, Stichtag)
    Stmt.setDate(2, Stichtag)
    Stmt.setDate(3, Stichtag)
    Anzahl = Stmt.executeUpdate()
    Stmt.close()

    MsgBox "Stichtag: " & Stichtag.Day & "." & _
           Stichtag.Month & "." & Stichtag.Year & Chr(13) & _
           Anzahl & " Mitgliederdatensätze aktualisiert.", 64, _
           "Altersaktualisierung"
    Exit Sub

Fehler:
    MsgBox "Fehler bei der Altersaktualisierung: " & Err & " - " & Error$, 16
    On Error Resume Next
    Stmt.close()
End Sub
' Beitragsordnung aus der beim Formularstart eingelesenen Konfiguration.
Sub BeitragAktualisieren()
    Dim Stmt As Object
    Dim SQL As String, Fall As String
    Dim Anzahl As Long, i As Integer, LetzteGrenze As Integer
    Dim Grenzen As Variant, Beitraege As Variant
    On Error GoTo Fehler

    If Not VereinsdatenVerfuegbar() Then Exit Sub

    Grenzen = Array(0, ALTERSGRENZE_2, ALTERSGRENZE_3, ALTERSGRENZE_4, ALTERSGRENZE_5, ALTERSGRENZE_6)
    Beitraege = Array(BEITRAG_1, BEITRAG_2, BEITRAG_3, BEITRAG_4, BEITRAG_5, BEITRAG_6)
    LetzteGrenze = 0
    If Beitraege(0) < 0 Then GoTo KonfigFehler
    For i = 1 To 5
        If Grenzen(i) <> 0 Then
            If Grenzen(i) <= LetzteGrenze Or Beitraege(i) < 0 Then GoTo KonfigFehler
            LetzteGrenze = Grenzen(i)
        End If
    Next i

    If MsgBox("Standardbeiträge anhand des gespeicherten Alters aktualisieren?", _
        36, "Mitgliedsbeiträge") <> 6 Then Exit Sub

    Fall = ""
    For i = 5 To 1 Step -1
        If Grenzen(i) > 0 Then
            Fall = Fall & "WHEN [Alter] >= " & CStr(Grenzen(i)) & _
                   " THEN " & CStr(Beitraege(i)) & " "
        End If
    Next i
    If Fall = "" Then
        Fall = CStr(Beitraege(0))
    Else
        Fall = "CASE " & Fall & "ELSE " & CStr(Beitraege(0)) & " END"
    End If
    SQL = "UPDATE [Stammdaten] SET [Beitrag] = " & Fall & _
          " WHERE [Sonderbeitrag] = FALSE " & _
          "AND [Eintritt] IS NOT NULL " & _
          "AND [Austritt] IS NULL " & _
          "AND [Alter] IS NOT NULL"
    Stmt = GetPreparedStatement(SQL)
    Anzahl = Stmt.executeUpdate()
    Stmt.close()
    MsgBox Anzahl & " Mitgliedsbeiträge aktualisiert.", 64, "Mitgliedsbeiträge"
    Exit Sub
KonfigFehler:
    MsgBox "Beitragsordnung prüfen: aktive Altersgrenzen müssen positiv und aufsteigend sein; Beiträge dürfen nicht negativ sein.", 16
    Exit Sub
Fehler:
    MsgBox "Fehler bei der Beitragsberechnung: " & Err & " - " & Error$, 16, "Fehler"
    On Error Resume Next
    Stmt.close()
End Sub

' =====================================================
' Vereinskonfiguration: Laden und Gültigkeitsprüfungen
' =====================================================

' Ereignis "Beim Laden" des Hauptformulars (nicht des Dokuments).
Public Sub SEPAFormularLaden(Optional oEvent As Variant)
    Dim Conn As Object
    VereinsdatenGeladen = False
    On Error GoTo Fehler
    Conn = ThisDatabaseDocument.DataSource.getConnection("", "")
    VereinsdatenGeladen = VereinsdatenEinlesen(Conn)
    Conn.close()
    Exit Sub

Fehler:
    MsgBox "Vereinsdaten konnten nicht geladen werden: " & Error$, 16
End Sub

' Ereignis "Beim Entladen" (optional, aber empfohlen).
Public Sub SEPAFormularEntladen(Optional oEvent As Variant)
    VereinsdatenGeladen = False
End Sub

Private Function VereinsdatenVerfuegbar() As Boolean
    If Not VereinsdatenGeladen Then
        SEPAFormularLaden()
    End If
    VereinsdatenVerfuegbar = VereinsdatenGeladen
End Function

' Nichtnegative Ganzzahlen ohne Tausendertrennzeichen oder Dezimalstellen.
Private Function ParameterGanzzahl(ByVal Wert As String, ByVal MinWert As Long, ByVal MaxWert As Long) As Integer
    Dim i As Long, Zahl As Double
    Wert = Trim(Wert)
    If Len(Wert) = 0 Or Len(Wert) > 10 Then Error 5
    For i = 1 To Len(Wert)
        If InStr("0123456789", Mid(Wert, i, 1)) = 0 Then Error 5
    Next i
    Zahl = CDbl(Wert)
    If Zahl < MinWert Or Zahl > MaxWert Then Error 5
    ParameterGanzzahl = CInt(Zahl)
End Function

' Prüft auch unmögliche Kalenderdaten, z.B. 2027-02-31.
Private Function GueltigesISOdatum(ByVal Wert As String) As Boolean
    Dim d As Date, j As Integer, m As Integer, t As Integer
    On Error GoTo Ungueltig
    If Len(Wert) <> 10 Then Exit Function
    If Mid(Wert, 5, 1) <> "-" Or Mid(Wert, 8, 1) <> "-" Then Exit Function
    If Not NurZeichen(Left(Wert, 4) & Mid(Wert, 6, 2) & Right(Wert, 2), "0123456789") Then Exit Function
    j = ParameterGanzzahl(Left(Wert, 4), 1900, 9999)
    m = ParameterGanzzahl(Mid(Wert, 6, 2), 1, 12)
    t = ParameterGanzzahl(Right(Wert, 2), 1, 31)
    d = DateSerial(j, m, t)
    GueltigesISOdatum = (Year(d) = j And Month(d) = m And Day(d) = t)
    Exit Function
Ungueltig:
    GueltigesISOdatum = False
End Function

' Eine Abfrage; alle Pflichtschlüssel werden einzeln kontrolliert.
Private Function VereinsdatenEinlesen(Conn As Object) As Boolean
    Dim Stmt As Object, Rs As Object
    Dim Namen As Variant, Werte(0 To 18) As String, Gesehen(0 To 18) As Boolean
    Dim i As Integer, Treffer As Integer
    Dim Schluessel As String, Wert As String, Fehlermeldung As String
    Dim StmtOffen As Boolean, RsOffen As Boolean
    Dim Grenzen As Variant, LetzteGrenze As Integer
    VereinsdatenEinlesen = False
    On Error GoTo Fehler

    Namen = Array("VEREINSNAME", "IBAN", "BIC", "GLAEUBIGER_ID", "SEPA_UMSTELLUNG", _
        "EINZUGSTAG", "EINZUGSMONAT", "VERWENDUNGSZWECK", "BEITRAG_1", "ALTERSGRENZE_2", _
        "BEITRAG_2", "ALTERSGRENZE_3", "BEITRAG_3", "ALTERSGRENZE_4", "BEITRAG_4", _
        "ALTERSGRENZE_5", "BEITRAG_5", "ALTERSGRENZE_6", "BEITRAG_6")

    Stmt = Conn.createStatement()
    StmtOffen = True
    Rs = Stmt.executeQuery(SQLFormat("SELECT [Parameter], [Wert] FROM [Vereinsdaten]"))
    RsOffen = True
    Do While Rs.next()
        Schluessel = UCase(Trim(Rs.getString(1)))
        Wert = Trim(Rs.getString(2))
        Treffer = -1
        For i = 0 To 18
            If Schluessel = Namen(i) Then
                Treffer = i
                Exit For
            End If
        Next i
        If Treffer >= 0 Then
            If Gesehen(Treffer) Then
                Fehlermeldung = "Parameter mehrfach vorhanden: " & Schluessel
                GoTo Aufraeumen
            End If
            Gesehen(Treffer) = True
            Werte(Treffer) = Wert
        End If
    Loop
    Rs.close()
    RsOffen = False
    Stmt.close()
    StmtOffen = False

    For i = 0 To 18
        If Not Gesehen(i) Then
            Fehlermeldung = "Parameter fehlt: " & Namen(i)
            GoTo Aufraeumen
        End If
    Next i

    Schluessel = "VEREINSNAME"
    VEREINS_NAME = Werte(0)
    If Len(VEREINS_NAME) = 0 Then
        Fehlermeldung = "Leerer Parameter: " & Schluessel
        GoTo Aufraeumen
    End If
    Schluessel = "IBAN"
    VEREINS_IBAN = UCase(Replace(Werte(1), " ", ""))
    Schluessel = "BIC"
    VEREINS_BIC = UCase(Replace(Werte(2), " ", ""))
    Schluessel = "GLAEUBIGER_ID"
    GLAEUBIGER_ID = UCase(Replace(Werte(3), " ", ""))
    Schluessel = "SEPA_UMSTELLUNG"
    SEPA_UMSTELLUNG = Werte(4)
    If Not GueltigesISOdatum(SEPA_UMSTELLUNG) Then
        Fehlermeldung = "Ungültiges Datum: " & Schluessel & " (JJJJ-MM-TT)"
        GoTo Aufraeumen
    End If
    Schluessel = "EINZUGSTAG"
    EINZUGSTAG = ParameterGanzzahl(Werte(5), 1, 31)
    Schluessel = "EINZUGSMONAT"
    EINZUGSMONAT = ParameterGanzzahl(Werte(6), 1, 12)
    Schluessel = "VERWENDUNGSZWECK"
    VERWENDUNGSZWECK = Werte(7)
    If Len(VERWENDUNGSZWECK) = 0 Then
        Fehlermeldung = "Leerer Parameter: " & Schluessel
        GoTo Aufraeumen
    End If
    Schluessel = "BEITRAG_1"
    BEITRAG_1 = ParameterGanzzahl(Werte(8), 0, 32767)
    Schluessel = "ALTERSGRENZE_2"
    ALTERSGRENZE_2 = ParameterGanzzahl(Werte(9), 0, 150)
    Schluessel = "BEITRAG_2"
    BEITRAG_2 = ParameterGanzzahl(Werte(10), 0, 32767)
    Schluessel = "ALTERSGRENZE_3"
    ALTERSGRENZE_3 = ParameterGanzzahl(Werte(11), 0, 150)
    Schluessel = "BEITRAG_3"
    BEITRAG_3 = ParameterGanzzahl(Werte(12), 0, 32767)
    Schluessel = "ALTERSGRENZE_4"
    ALTERSGRENZE_4 = ParameterGanzzahl(Werte(13), 0, 150)
    Schluessel = "BEITRAG_4"
    BEITRAG_4 = ParameterGanzzahl(Werte(14), 0, 32767)
    Schluessel = "ALTERSGRENZE_5"
    ALTERSGRENZE_5 = ParameterGanzzahl(Werte(15), 0, 150)
    Schluessel = "BEITRAG_5"
    BEITRAG_5 = ParameterGanzzahl(Werte(16), 0, 32767)
    Schluessel = "ALTERSGRENZE_6"
    ALTERSGRENZE_6 = ParameterGanzzahl(Werte(17), 0, 150)
    Schluessel = "BEITRAG_6"
    BEITRAG_6 = ParameterGanzzahl(Werte(18), 0, 32767)

    ' Prüfung der Beitragsstaffel bereits beim Laden.
    Grenzen = Array(0, ALTERSGRENZE_2, ALTERSGRENZE_3, ALTERSGRENZE_4, ALTERSGRENZE_5, ALTERSGRENZE_6)
    LetzteGrenze = 0
    For i = 1 To 5
        If Grenzen(i) <> 0 Then
            If Grenzen(i) <= LetzteGrenze Then
                Fehlermeldung = "Aktive Altersgrenzen müssen streng aufsteigen."
                GoTo Aufraeumen
            End If
            LetzteGrenze = Grenzen(i)
        End If
    Next i
    ' 2000 ist ein Schaltjahr; der Export prüft das konkrete Folgejahr.
    If Month(DateSerial(2000, EINZUGSMONAT, EINZUGSTAG)) <> EINZUGSMONAT Then
        Fehlermeldung = "Ungültiger regelmäßiger Einzugstermin."
        GoTo Aufraeumen
    End If
    VereinsdatenEinlesen = True
    Exit Function

Fehler:
    Fehlermeldung = "Parameter: " & Schluessel & Chr(10) & Err & " - " & Error$
Aufraeumen:
    On Error Resume Next
    If RsOffen Then Rs.close()
    If StmtOffen Then Stmt.close()
    MsgBox "Vereinsdaten nicht geladen:" & Chr(10) & Fehlermeldung, 16, "Vereinsdaten"
End Function

' Prüft Zeichenklassen; keine Abfrage bei Banken.
Private Function NurZeichen(ByVal Wert As String, ByVal Erlaubt As String) As Boolean
    Dim i As Long
    If Len(Wert) = 0 Then Exit Function
    For i = 1 To Len(Wert)
        If InStr(Erlaubt, Mid(Wert, i, 1)) = 0 Then Exit Function
    Next i
    NurZeichen = True
End Function

' Formale Plausibilität deutscher Gläubiger-IDs (inkl. Prüfziffer).
Private Function GlaeubigerIDPlausibel(ByVal Wert As String) As Boolean
    Dim Nummer As String, i As Integer
    If Len(Wert) <> 18 Or Left(Wert, 2) <> "DE" Then Exit Function
    If Not NurZeichen(Mid(Wert, 3, 2), "0123456789") Then Exit Function
    If Not NurZeichen(Mid(Wert, 5, 3), "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789") Then Exit Function
    If Not NurZeichen(Mid(Wert, 8), "0123456789") Then Exit Function
    Nummer = Mid(Wert, 8) & Left(Wert, 4)
    For i = 0 To 25
        Nummer = Replace(Nummer, Chr(65 + i), CStr(10 + i))
    Next i
    GlaeubigerIDPlausibel = (Mod97(Nummer) = 1)
End Function

' Bankdaten erst vor dem Export prüfen. Demo-Beitragsberechnung
' bleibt auch mit ungültigen Bank-Platzhaltern möglich.
Private Function VereinsbankdatenPlausibel() As Boolean
    Dim Hinweis As String
    If Not ValidateIban(VEREINS_IBAN) Then
        Hinweis = "IBAN des Vereins ist ungültig."
    ElseIf Not GlaeubigerIDPlausibel(GLAEUBIGER_ID) Then
        Hinweis = "Deutsche Gläubiger-ID ist ungültig."
    ElseIf Len(VEREINS_BIC) <> 8 And Len(VEREINS_BIC) <> 11 Then
        Hinweis = "BIC muss 8 oder 11 Zeichen enthalten."
    ElseIf Not NurZeichen(Left(VEREINS_BIC, 6), "ABCDEFGHIJKLMNOPQRSTUVWXYZ") Then
        Hinweis = "BIC: Bank- und Ländercode prüfen."
    ElseIf Not NurZeichen(VEREINS_BIC, "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789") Then
        Hinweis = "BIC enthält unzulässige Zeichen."
    Else
        VereinsbankdatenPlausibel = True
        Exit Function
    End If
    MsgBox Hinweis & Chr(10) & "Bitte Tabelle Vereinsdaten korrigieren und das Formular erneut öffnen.", 16, "SEPA"
End Function
