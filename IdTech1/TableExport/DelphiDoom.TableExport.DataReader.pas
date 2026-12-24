{******************************************************************************}
{                                                                              }
{  DelphiDoom: TableExport library - reads a DDTABLES text                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.TableExport.DataReader;

{$I DelphiDoom.TableExport.inc}

interface

uses
  System.SysUtils, DelphiDoom.TableExport.Types, DelphiDoom.TableExport.Intf,
  DelphiDoom.TableExport.DataTables;

type
  /// <summary>
  ///   Reads the neutral DDTABLES text of TExportDataWriter (issue #272). The columns are found by
  ///   name, so their order can change; a column that the text does not have leaves the field at
  ///   zero (or empty). Everything else that is not as the writer writes it (an unknown column, a
  ///   number that is not a number, a missing line) raises ETableExportException with the line
  /// </summary>
  TExportDataReader = class
  strict private
    type
      /// <summary>What a column of the text fills</summary>
      TColumnKind = (ckStateName, ckSpriteName, ckStateNumber, ckHasAction, ckAction, ckHasParams, ckParams,
        ckThingText, ckThingNumber, ckSoundText, ckSoundNumber, ckMusicText);
      /// <summary>The table whose line of columns is read</summary>
      TTable = (tbStates, tbThings, tbSounds, tbMusic);
      /// <summary>The enumerations whose section NAMES the text has already given</summary>
      TExportEnumSet = set of TExportEnum;
      /// <summary>A column of the text and the field it fills</summary>
      TColumn = record
        Kind: TColumnKind;
        StateField: TExportStateField;
        ThingField: TExportThingField;
        ThingText: TExportThingText;
        SoundField: TExportSoundField;
        SoundText: TExportSoundText;
        MusicText: TExportMusicText;
      end;
    var
      FLines: TArray<string>;
      FLine: Integer;
    class function SplitLines(const AText: string): TArray<string>; static;
    procedure Fail(const AMessage: string);
    function NextLine: string;
    function NextFields: TArray<string>;
    function ToInteger(const AText: string): Integer;
    function ToBoolean(const AText: string): Boolean;
    function ToText(const AText: string): string;
    function ReadHeader(const AWord: string; AMinimumFields: Integer): TArray<string>;
    function ReadColumns(ATable: TTable): TArray<TColumn>;
    function PeekWord: string;
    procedure ReadSprites(const ATables: TExportDataTables);
    procedure ReadStates(const ATables: TExportDataTables);
    procedure ReadThings(const ATables: TExportDataTables);
    procedure ReadSounds(const ATables: TExportDataTables);
    procedure ReadMusic(const ATables: TExportDataTables);
    procedure ReadNames(const ATables: TExportDataTables; var ASeen: TExportEnumSet);
  public
    /// <summary>The tables of the text, as the two sources of TableExport</summary>
    /// <exception cref="ETableExportException">The text is not a valid DDTABLES text</exception>
    procedure Read(const AText: string; out AThings: IExportThingSource; out AStates: IExportStateSource); overload;
    /// <summary>
    ///   As above, with the sounds and the songs of the optional sections SOUNDS and MUSIC (a text
    ///   without them gives empty tables)
    /// </summary>
    /// <exception cref="ETableExportException">The text is not a valid DDTABLES text</exception>
    procedure Read(const AText: string; out AThings: IExportThingSource; out AStates: IExportStateSource;
      out ASounds: IExportSoundSource); overload;
    /// <summary>
    ///   As above, with the names of the enumerations of the optional sections NAMES (issue #272, slice 7);
    ///   an enumeration without its section has no names
    /// </summary>
    /// <exception cref="ETableExportException">The text is not a valid DDTABLES text</exception>
    procedure Read(const AText: string; out AThings: IExportThingSource; out AStates: IExportStateSource;
      out ASounds: IExportSoundSource; out AEnums: IExportEnumNames); overload;
  end;

implementation

uses
  System.StrUtils, DelphiDoom.TableExport.DataFormat;

const
  SDataLine = 'DDTABLES line %d: %s';
  SDataNoSignature = 'the text does not start with DDTABLES';
  SDataVersion = 'version %s is not supported (only %d)';
  SDataEndOfText = 'the text ends before END';
  SDataExpected = '%s expected, found "%s"';
  SDataNumber = '"%s" is not a number';
  SDataBoolean = '"%s" is not 0 or 1';
  SDataEscape = '"%s" has a backslash that is not \\, \t, \r or \n';
  SDataColumn = 'unknown column "%s"';
  SDataDuplicateColumn = 'column "%s" twice';
  SDataFieldCount = '%d fields, %d columns';
  SDataNameCount = '%d states with a name, %d states';
  SDataAfterEnd = 'text after END';
  SDataEnumKind = 'unknown enumeration "%s"';
  SDataDuplicateEnum = 'names of the enumeration "%s" twice';
  SDataNegativeCount = 'negative count %d';

{ TExportDataReader }

class function TExportDataReader.SplitLines(const AText: string): TArray<string>;
var
  LStart: Integer;
  LIndex: Integer;
  LCount: Integer;
begin
  // Every line stays, the empty ones too: an empty sprite name is an empty line
  SetLength(Result, 16);
  LCount := 0;
  LStart := 1;
  LIndex := 1;
  while LIndex <= Length(AText) + 1 do
  begin
    if (LIndex > Length(AText)) or CharInSet(AText[LIndex], [#10, #13]) then
    begin
      if LCount = Length(Result) then
        SetLength(Result, LCount * 2);
      Result[LCount] := Copy(AText, LStart, LIndex - LStart);
      Inc(LCount);
      if (LIndex < Length(AText)) and (AText[LIndex] = #13) and (AText[LIndex + 1] = #10) then
        Inc(LIndex);
      LStart := LIndex + 1;
    end;
    Inc(LIndex);
  end;
  SetLength(Result, LCount);
end;

procedure TExportDataReader.Fail(const AMessage: string);
begin
  raise ETableExportException.CreateFmt(SDataLine, [FLine, AMessage]);
end;

function TExportDataReader.NextLine: string;
begin
  if FLine >= Length(FLines) then
  begin
    FLine := Length(FLines);
    Fail(SDataEndOfText);
  end;
  Result := FLines[FLine];
  Inc(FLine);
end;

function TExportDataReader.NextFields: TArray<string>;
begin
  Result := TExportDataFormat.SplitFields(NextLine);
end;

function TExportDataReader.ToInteger(const AText: string): Integer;
begin
  if not TryStrToInt(AText, Result) then
    Fail(Format(SDataNumber, [AText]));
end;

function TExportDataReader.ToBoolean(const AText: string): Boolean;
begin
  if AText = '1' then
    Result := True
  else if AText = '0' then
    Result := False
  else
  begin
    Result := False;
    Fail(Format(SDataBoolean, [AText]));
  end;
end;

function TExportDataReader.ToText(const AText: string): string;
begin
  if not TExportDataFormat.TryDecode(AText, Result) then
    Fail(Format(SDataEscape, [AText]));
end;

function TExportDataReader.ReadHeader(const AWord: string; AMinimumFields: Integer): TArray<string>;
var
  LLine: string;
begin
  LLine := NextLine;
  Result := TExportDataFormat.SplitFields(LLine);
  if (Result[0] <> AWord) or (Length(Result) < AMinimumFields) then
    Fail(Format(SDataExpected, [AWord, LLine]));
end;

function TExportDataReader.PeekWord: string;
begin
  if FLine >= Length(FLines) then
    Exit('');
  Result := TExportDataFormat.SplitFields(FLines[FLine])[0];
end;

function TExportDataReader.ReadColumns(ATable: TTable): TArray<TColumn>;
var
  LNames: TArray<string>;
  LSeen: TArray<string>;
  LIndex: Integer;
  LName: string;
  LColumn: TColumn;
  LFound: Boolean;
  LStateField: TExportStateField;
  LThingField: TExportThingField;
  LThingText: TExportThingText;
  LSoundField: TExportSoundField;
  LSoundText: TExportSoundText;
  LMusicText: TExportMusicText;
begin
  LNames := ReadHeader(TExportDataFormat.COLUMNS, 1);
  SetLength(Result, Length(LNames) - 1);
  for LIndex := 1 to High(LNames) do
  begin
    LName := LNames[LIndex];
    if IndexText(LName, LSeen) >= 0 then
      Fail(Format(SDataDuplicateColumn, [LName]));
    LSeen := LSeen + [LName];
    LColumn := Default(TColumn);
    LFound := False;
    case ATable of
      tbMusic:
        for LMusicText := Low(TExportMusicText) to High(TExportMusicText) do
          if SameText(LName, TExportDataFormat.MusicTextName(LMusicText)) then
          begin
            LColumn.Kind := ckMusicText;
            LColumn.MusicText := LMusicText;
            LFound := True;
          end;
      tbSounds:
        begin
          for LSoundText := Low(TExportSoundText) to High(TExportSoundText) do
            if SameText(LName, TExportDataFormat.SoundTextName(LSoundText)) then
            begin
              LColumn.Kind := ckSoundText;
              LColumn.SoundText := LSoundText;
              LFound := True;
            end;
          for LSoundField := Low(TExportSoundField) to High(TExportSoundField) do
            if SameText(LName, TExportDataFormat.SoundFieldName(LSoundField)) then
            begin
              LColumn.Kind := ckSoundNumber;
              LColumn.SoundField := LSoundField;
              LFound := True;
            end;
        end;
      tbThings:
      begin
        for LThingText := Low(TExportThingText) to High(TExportThingText) do
          if SameText(LName, TExportDataFormat.ThingTextName(LThingText)) then
          begin
            LColumn.Kind := ckThingText;
            LColumn.ThingText := LThingText;
            LFound := True;
          end;
        for LThingField := Low(TExportThingField) to High(TExportThingField) do
          if SameText(LName, TExportDataFormat.ThingFieldName(LThingField)) then
          begin
            LColumn.Kind := ckThingNumber;
            LColumn.ThingField := LThingField;
            LFound := True;
          end;
      end;
      tbStates:
      begin
        LFound := True;
        if SameText(LName, TExportDataFormat.COLUMN_STATE_NAME) then
          LColumn.Kind := ckStateName
        else if SameText(LName, TExportDataFormat.COLUMN_SPRITE_NAME) then
          LColumn.Kind := ckSpriteName
        else if SameText(LName, TExportDataFormat.COLUMN_HAS_ACTION) then
          LColumn.Kind := ckHasAction
        else if SameText(LName, TExportDataFormat.COLUMN_ACTION) then
          LColumn.Kind := ckAction
        else if SameText(LName, TExportDataFormat.COLUMN_HAS_PARAMS) then
          LColumn.Kind := ckHasParams
        else if SameText(LName, TExportDataFormat.COLUMN_PARAMS) then
          LColumn.Kind := ckParams
        else
        begin
          LFound := False;
          for LStateField := Low(TExportStateField) to High(TExportStateField) do
            if SameText(LName, TExportDataFormat.StateFieldName(LStateField)) then
            begin
              LColumn.Kind := ckStateNumber;
              LColumn.StateField := LStateField;
              LFound := True;
            end;
        end;
      end;
    end;
    if not LFound then
      Fail(Format(SDataColumn, [LName]));
    Result[LIndex - 1] := LColumn;
  end;
end;

procedure TExportDataReader.ReadSprites(const ATables: TExportDataTables);
var
  LCount: Integer;
  LIndex: Integer;
begin
  LCount := ToInteger(ReadHeader(TExportDataFormat.SECTION_SPRITES, 2)[1]);
  for LIndex := 0 to LCount - 1 do
    ATables.AddSprite(ToText(NextLine));
end;

procedure TExportDataReader.ReadStates(const ATables: TExportDataTables);
var
  LHeader: TArray<string>;
  LColumns: TArray<TColumn>;
  LFields: TArray<string>;
  LCount: Integer;
  LNameCount: Integer;
  LIndex: Integer;
  LField: Integer;
  LState: TExportState;
  LName: string;
begin
  LHeader := ReadHeader(TExportDataFormat.SECTION_STATES, 3);
  LCount := ToInteger(LHeader[1]);
  LNameCount := ToInteger(LHeader[2]);
  if (LNameCount < 0) or (LNameCount > LCount) then
    Fail(Format(SDataNameCount, [LNameCount, LCount]));
  ATables.SetNameCount(LNameCount);
  LColumns := ReadColumns(tbStates);
  for LIndex := 0 to LCount - 1 do
  begin
    LFields := NextFields;
    if Length(LFields) <> Length(LColumns) then
      Fail(Format(SDataFieldCount, [Length(LFields), Length(LColumns)]));
    LState := Default(TExportState);
    LName := '';
    for LField := 0 to High(LColumns) do
      case LColumns[LField].Kind of
        ckStateName: LName := ToText(LFields[LField]);
        ckSpriteName: LState.SpriteName := ToText(LFields[LField]);
        ckStateNumber: LState.Numbers[LColumns[LField].StateField] := ToInteger(LFields[LField]);
        ckHasAction: LState.HasAction := ToBoolean(LFields[LField]);
        ckAction: LState.ActionName := ToText(LFields[LField]);
        ckHasParams: LState.HasParams := ToBoolean(LFields[LField]);
        ckParams: LState.Params := ToText(LFields[LField]);
      end;
    ATables.AddState(LState, LName);
  end;
end;

procedure TExportDataReader.ReadThings(const ATables: TExportDataTables);
var
  LColumns: TArray<TColumn>;
  LFields: TArray<string>;
  LCount: Integer;
  LIndex: Integer;
  LField: Integer;
  LThing: TExportThing;
begin
  LCount := ToInteger(ReadHeader(TExportDataFormat.SECTION_THINGS, 2)[1]);
  LColumns := ReadColumns(tbThings);
  for LIndex := 0 to LCount - 1 do
  begin
    LFields := NextFields;
    if Length(LFields) <> Length(LColumns) then
      Fail(Format(SDataFieldCount, [Length(LFields), Length(LColumns)]));
    LThing := Default(TExportThing);
    for LField := 0 to High(LColumns) do
      case LColumns[LField].Kind of
        ckThingText: LThing.Texts[LColumns[LField].ThingText] := ToText(LFields[LField]);
        ckThingNumber: LThing.Numbers[LColumns[LField].ThingField] := ToInteger(LFields[LField]);
      end;
    ATables.AddThing(LThing);
  end;
end;

procedure TExportDataReader.ReadSounds(const ATables: TExportDataTables);
var
  LColumns: TArray<TColumn>;
  LFields: TArray<string>;
  LCount: Integer;
  LIndex: Integer;
  LField: Integer;
  LSound: TExportSound;
begin
  LCount := ToInteger(ReadHeader(TExportDataFormat.SECTION_SOUNDS, 2)[1]);
  LColumns := ReadColumns(tbSounds);
  for LIndex := 0 to LCount - 1 do
  begin
    LFields := NextFields;
    if Length(LFields) <> Length(LColumns) then
      Fail(Format(SDataFieldCount, [Length(LFields), Length(LColumns)]));
    LSound := Default(TExportSound);
    for LField := 0 to High(LColumns) do
      case LColumns[LField].Kind of
        ckSoundText: LSound.Texts[LColumns[LField].SoundText] := ToText(LFields[LField]);
        ckSoundNumber: LSound.Numbers[LColumns[LField].SoundField] := ToInteger(LFields[LField]);
      end;
    ATables.AddSound(LSound);
  end;
end;

procedure TExportDataReader.ReadMusic(const ATables: TExportDataTables);
var
  LColumns: TArray<TColumn>;
  LFields: TArray<string>;
  LCount: Integer;
  LIndex: Integer;
  LField: Integer;
  LMusic: TExportMusic;
begin
  LCount := ToInteger(ReadHeader(TExportDataFormat.SECTION_MUSIC, 2)[1]);
  LColumns := ReadColumns(tbMusic);
  for LIndex := 0 to LCount - 1 do
  begin
    LFields := NextFields;
    if Length(LFields) <> Length(LColumns) then
      Fail(Format(SDataFieldCount, [Length(LFields), Length(LColumns)]));
    LMusic := Default(TExportMusic);
    for LField := 0 to High(LColumns) do
      if LColumns[LField].Kind = ckMusicText then
        LMusic.Texts[LColumns[LField].MusicText] := ToText(LFields[LField]);
    ATables.AddMusic(LMusic);
  end;
end;

procedure TExportDataReader.ReadNames(const ATables: TExportDataTables; var ASeen: TExportEnumSet);
var
  LHeader: TArray<string>;
  LKind: TExportEnum;
  LCount: Integer;
  LIndex: Integer;
  LNames: TArray<string>;
begin
  LHeader := ReadHeader(TExportDataFormat.SECTION_NAMES, 3);
  if not TExportDataFormat.TryEnumKind(LHeader[1], LKind) then
    Fail(Format(SDataEnumKind, [LHeader[1]]));
  if LKind in ASeen then
    Fail(Format(SDataDuplicateEnum, [LHeader[1]]));
  Include(ASeen, LKind);
  LCount := ToInteger(LHeader[2]);
  if LCount < 0 then
    Fail(Format(SDataNegativeCount, [LCount]));
  SetLength(LNames, LCount);
  for LIndex := 0 to LCount - 1 do
    LNames[LIndex] := ToText(NextLine);
  ATables.SetEnumNames(LKind, LNames);
end;

procedure TExportDataReader.Read(const AText: string; out AThings: IExportThingSource;
  out AStates: IExportStateSource);
var
  LSounds: IExportSoundSource;
begin
  Read(AText, AThings, AStates, LSounds);
end;

procedure TExportDataReader.Read(const AText: string; out AThings: IExportThingSource;
  out AStates: IExportStateSource; out ASounds: IExportSoundSource);
var
  LEnums: IExportEnumNames;
begin
  Read(AText, AThings, AStates, ASounds, LEnums);
end;

procedure TExportDataReader.Read(const AText: string; out AThings: IExportThingSource;
  out AStates: IExportStateSource; out ASounds: IExportSoundSource; out AEnums: IExportEnumNames);
var
  LTables: TExportDataTables;
  LKeep: IExportThingSource;
  LHeader: TArray<string>;
  LSeen: TExportEnumSet;
begin
  AThings := nil;
  AStates := nil;
  ASounds := nil;
  AEnums := nil;
  FLines := SplitLines(AText);
  FLine := 0;
  LTables := TExportDataTables.Create;
  LKeep := LTables;
  LHeader := TExportDataFormat.SplitFields(NextLine);
  if LHeader[0] <> TExportDataFormat.SIGNATURE then
    Fail(SDataNoSignature);
  if Length(LHeader) < 2 then
    Fail(Format(SDataVersion, ['', TExportDataFormat.VERSION]));
  if LHeader[1] <> IntToStr(TExportDataFormat.VERSION) then
    Fail(Format(SDataVersion, [LHeader[1], TExportDataFormat.VERSION]));
  ReadSprites(LTables);
  ReadStates(LTables);
  ReadThings(LTables);
  if PeekWord = TExportDataFormat.SECTION_SOUNDS then
    ReadSounds(LTables);
  if PeekWord = TExportDataFormat.SECTION_MUSIC then
    ReadMusic(LTables);
  LSeen := [];
  while PeekWord = TExportDataFormat.SECTION_NAMES do
    ReadNames(LTables, LSeen);
  ReadHeader(TExportDataFormat.FINISH, 1);
  while FLine < Length(FLines) do
    if NextLine <> '' then
      Fail(SDataAfterEnd);
  AThings := LTables;
  AStates := LTables;
  ASounds := LTables;
  AEnums := LTables;
end;

end.
