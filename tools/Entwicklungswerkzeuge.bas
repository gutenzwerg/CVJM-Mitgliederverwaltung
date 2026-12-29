REM  *****  BASIC  *****
'
' Entwicklungswerkzeuge für die CVJM-Mitgliederverwaltung
' Als eigenständiges Modul in der ODB-Datei speichern.
' Aufruf: ExportDatenbankstruktur aus dem Base-Hauptfenster.
' Dieses Werkzeug benötigt weder das SEPA-Formular noch das Hauptmodul.
' Es liest nur Firebird-Systemmetadaten und gespeicherte Abfragetexte.
' Es exportiert keine Tabelleninhalte, auch nicht aus Vereinsdaten.
' SQL-Definitionen können dennoch vertrauliche Angaben enthalten.
'
Sub ExportDatenbankstruktur
    Dim DBdoc As Object, Conn As Object, Picker As Object, SFA As Object
    Dim Out As Object, Stream As Object
    Dim Dateien As Variant
    Dim URL As String, Bericht As String, Schritt As String, Fehlermeldung As String
    Dim ConnOffen As Boolean, OutOffen As Boolean
    On Error GoTo Fehler

    Schritt = "Datenbankverbindung"
    DBdoc = ThisDatabaseDocument
    Conn = DBdoc.DataSource.getConnection("", "")
    ConnOffen = True
    Schritt = "Firebird-Systemtabellen"
    Bericht = "DATENBANKSTRUKTUR - FIREBIRD" & Chr(10)
    Bericht = Bericht & StrukturSQL(Conn, "TABELLEN UND SPALTEN", "SELECT TRIM(RF.RDB$RELATION_NAME), TRIM(RF.RDB$FIELD_NAME), RF.RDB$FIELD_POSITION, F.RDB$FIELD_TYPE, F.RDB$FIELD_SUB_TYPE, F.RDB$FIELD_LENGTH, F.RDB$CHARACTER_LENGTH, F.RDB$FIELD_PRECISION, F.RDB$FIELD_SCALE, RF.RDB$NULL_FLAG, F.RDB$NULL_FLAG, TRIM(RF.RDB$FIELD_SOURCE) FROM RDB$RELATION_FIELDS RF JOIN RDB$FIELDS F ON RF.RDB$FIELD_SOURCE=F.RDB$FIELD_NAME JOIN RDB$RELATIONS R ON RF.RDB$RELATION_NAME=R.RDB$RELATION_NAME WHERE COALESCE(R.RDB$SYSTEM_FLAG,0)=0 ORDER BY RF.RDB$RELATION_NAME, RF.RDB$FIELD_POSITION")
    Bericht = Bericht & StrukturSQL(Conn, "FREMDschluessel", "SELECT TRIM(RDB$CONSTRAINT_NAME), TRIM(RDB$CONST_NAME_UQ), RDB$UPDATE_RULE, RDB$DELETE_RULE FROM RDB$REF_CONSTRAINTS")
    Bericht = Bericht & StrukturSQL(Conn, "CHECK-CONSTRAINTS", "SELECT TRIM(RDB$CONSTRAINT_NAME), TRIM(RDB$TRIGGER_NAME) FROM RDB$CHECK_CONSTRAINTS")
    Bericht = Bericht & Chr(10) & "FIREBIRD-SYSTEMMETADATEN" & Chr(10)
    Bericht = Bericht & StrukturSQL(Conn, "VIEWS", "SELECT TRIM(RDB$RELATION_NAME), RDB$VIEW_SOURCE FROM RDB$RELATIONS WHERE COALESCE(RDB$SYSTEM_FLAG,0)=0 AND RDB$VIEW_SOURCE IS NOT NULL")
    Bericht = Bericht & StrukturSQL(Conn, "FELDDEFINITIONEN", "SELECT TRIM(RF.RDB$RELATION_NAME), TRIM(RF.RDB$FIELD_NAME), RF.RDB$DEFAULT_SOURCE, F.RDB$DEFAULT_SOURCE, F.RDB$COMPUTED_SOURCE, F.RDB$VALIDATION_SOURCE, TRIM(RF.RDB$GENERATOR_NAME), RF.RDB$IDENTITY_TYPE FROM RDB$RELATION_FIELDS RF JOIN RDB$FIELDS F ON RF.RDB$FIELD_SOURCE=F.RDB$FIELD_NAME JOIN RDB$RELATIONS R ON RF.RDB$RELATION_NAME=R.RDB$RELATION_NAME WHERE COALESCE(R.RDB$SYSTEM_FLAG,0)=0")
    Bericht = Bericht & StrukturSQL(Conn, "INDIZES", "SELECT TRIM(I.RDB$RELATION_NAME), TRIM(I.RDB$INDEX_NAME), I.RDB$UNIQUE_FLAG, I.RDB$INDEX_TYPE, TRIM(S.RDB$FIELD_NAME), S.RDB$FIELD_POSITION, I.RDB$EXPRESSION_SOURCE FROM RDB$INDICES I LEFT JOIN RDB$INDEX_SEGMENTS S ON I.RDB$INDEX_NAME=S.RDB$INDEX_NAME WHERE COALESCE(I.RDB$SYSTEM_FLAG,0)=0 ORDER BY I.RDB$INDEX_NAME,S.RDB$FIELD_POSITION")
    Bericht = Bericht & StrukturSQL(Conn, "CONSTRAINTS", "SELECT TRIM(RC.RDB$RELATION_NAME), TRIM(RC.RDB$CONSTRAINT_NAME), TRIM(RC.RDB$CONSTRAINT_TYPE), TRIM(RC.RDB$INDEX_NAME) FROM RDB$RELATION_CONSTRAINTS RC JOIN RDB$RELATIONS R ON RC.RDB$RELATION_NAME=R.RDB$RELATION_NAME WHERE COALESCE(R.RDB$SYSTEM_FLAG,0)=0")
    Bericht = Bericht & StrukturSQL(Conn, "TRIGGER", "SELECT TRIM(RDB$TRIGGER_NAME), TRIM(RDB$RELATION_NAME), RDB$TRIGGER_TYPE, RDB$TRIGGER_SEQUENCE, RDB$TRIGGER_INACTIVE, RDB$TRIGGER_SOURCE FROM RDB$TRIGGERS WHERE COALESCE(RDB$SYSTEM_FLAG,0)=0")
    Bericht = Bericht & StrukturSQL(Conn, "SEQUENZEN (ohne aktuellen Wert)", "SELECT TRIM(RDB$GENERATOR_NAME) FROM RDB$GENERATORS WHERE COALESCE(RDB$SYSTEM_FLAG,0)=0")
    Bericht = Bericht & StrukturSQL(Conn, "PROZEDUREN", "SELECT TRIM(RDB$PROCEDURE_NAME), RDB$PROCEDURE_SOURCE FROM RDB$PROCEDURES WHERE COALESCE(RDB$SYSTEM_FLAG,0)=0")
    Bericht = Bericht & StrukturBaseAbfragen(DBdoc)

    Conn.close()
    ConnOffen = False

    Schritt = "Dateiauswahldialog"
    Picker = CreateUnoService("com.sun.star.ui.dialogs.FilePicker")
    Picker.initialize(Array(com.sun.star.ui.dialogs.TemplateDescription.FILESAVE_SIMPLE))
    Picker.appendFilter("Text", "*.txt")
    Picker.setDefaultName("Datenbankstruktur.txt")
    If Picker.execute() = 0 Then Exit Sub
    Dateien = Picker.getFiles()
    URL = Dateien(0)
    If LCase(Right(URL,4)) <> ".txt" Then URL = URL & ".txt"
    Schritt = "Datei schreiben"
    SFA = CreateUnoService("com.sun.star.ucb.SimpleFileAccess")
    If SFA.exists(URL) Then
        If MsgBox("Vorhandene Datei ersetzen?", 36) <> 6 Then Exit Sub
        SFA.kill(URL)
    End If
    Stream = SFA.openFileWrite(URL)
    Out = CreateUnoService("com.sun.star.io.TextOutputStream")
    Out.setOutputStream(Stream)
    OutOffen = True
    Out.setEncoding("UTF-8")
    Out.writeString(Bericht)
    Out.closeOutput()
    OutOffen = False
    MsgBox "Strukturexport erstellt. Bitte vor Weitergabe auf persoenliche Angaben in SQL-Definitionen pruefen.", 64
    Exit Sub
Fehler:
    Fehlermeldung = "Export fehlgeschlagen bei: " & Schritt & Chr(10) & Err & " - " & Error$
    On Error Resume Next
    If OutOffen Then Out.closeOutput()
    If ConnOffen Then Conn.close()
    MsgBox Fehlermeldung, 16
End Sub

Private Function StrukturSQL(Conn As Object, Titel As String, Sql As String) As String
    Dim Stmt As Object, RS As Object, M As Object
    Dim S As String, I As Long, V As String, Fehlermeldung As String
    Dim StmtOffen As Boolean, RsOffen As Boolean
    S = Chr(10) & Titel & Chr(10)
    On Error GoTo Fehler
    Stmt = Conn.createStatement()
    StmtOffen = True
    RS = Stmt.executeQuery(Sql)
    RsOffen = True
    M = RS.getMetaData()
    For I = 1 To M.getColumnCount()
        S = S & M.getColumnName(I) & " | "
    Next I
    S = S & Chr(10)
    Do While RS.next()
        For I = 1 To M.getColumnCount()
            V = RS.getString(I)
            If RS.wasNull() Then V = "<NULL>"
            S = S & V & " | "
        Next I
        S = S & Chr(10)
    Loop
    RS.close()
    RsOffen = False
    Stmt.close()
    StmtOffen = False
    StrukturSQL = S
    Exit Function
Fehler:
    Fehlermeldung = Err & " - " & Error$
    On Error Resume Next
    If RsOffen Then RS.close()
    If StmtOffen Then Stmt.close()
    StrukturSQL = S & "[Nicht exportiert: " & Fehlermeldung & "]" & Chr(10)
End Function

Private Function StrukturBaseAbfragen(DBdoc As Object) As String
    Dim Queries As Object, Q As Object, QName As Variant, S As String
    S = Chr(10) & "GESPEICHERTE BASE-ABFRAGEN" & Chr(10)
    On Error GoTo Fehler
    Queries = DBdoc.DataSource.getQueryDefinitions()
    For Each QName In Queries.getElementNames()
        Q = Queries.getByName(QName)
        S = S & Chr(10) & "ABFRAGE: " & QName & Chr(10) & Q.Command & Chr(10)
    Next QName
    StrukturBaseAbfragen = S
    Exit Function
Fehler:
    StrukturBaseAbfragen = S & "[Nicht exportiert: " & Err & " - " & Error$ & "]" & Chr(10)
End Function
