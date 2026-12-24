{******************************************************************************}
{                                                                              }
{  DelphiDoom: TableExport library - writes the tables as DDTABLES text        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.TableExport.DataWriter;

{$I DelphiDoom.TableExport.inc}

interface

uses
  System.SysUtils, DelphiDoom.TableExport.Types, DelphiDoom.TableExport.Intf;

type
  /// <summary>
  ///   Writes the sprites, the states and the things of two sources as the neutral DDTABLES text
  ///   (issue #272): every field of the model, one line for each record, the action by name.
  ///   TExportDataReader reads it back
  /// </summary>
  TExportDataWriter = class
  strict private
    FThings: IExportThingSource;
    FStates: IExportStateSource;
    FSounds: IExportSoundSource;
    FEnums: IExportEnumNames;
    procedure WriteLine(const ABuilder: TStringBuilder; const AFields: array of string);
    procedure WriteSprites(const ABuilder: TStringBuilder);
    procedure WriteStates(const ABuilder: TStringBuilder);
    procedure WriteThings(const ABuilder: TStringBuilder);
    procedure WriteSounds(const ABuilder: TStringBuilder);
    procedure WriteMusic(const ABuilder: TStringBuilder);
    procedure WriteNames(const ABuilder: TStringBuilder);
  public
    /// <summary>A writer of the tables of two sources</summary>
    /// <exception cref="EArgumentNilException">AThings or AStates is nil</exception>
    constructor Create(const AThings: IExportThingSource; const AStates: IExportStateSource); overload;
    /// <summary>A writer that writes the sounds and the songs too (the sections SOUNDS and MUSIC)</summary>
    /// <exception cref="EArgumentNilException">A parameter is nil</exception>
    constructor Create(const AThings: IExportThingSource; const AStates: IExportStateSource;
      const ASounds: IExportSoundSource); overload;
    /// <summary>
    ///   A writer that writes after MUSIC a section NAMES for every enumeration of AEnums that has values
    ///   (issue #272, slice 7): the names that the generator of the unit of the tables checks against the
    ///   enumerations of the game
    /// </summary>
    /// <exception cref="EArgumentNilException">A parameter is nil</exception>
    constructor Create(const AThings: IExportThingSource; const AStates: IExportStateSource;
      const ASounds: IExportSoundSource; const AEnums: IExportEnumNames); overload;
    /// <summary>The whole text, the lines ended by CR LF</summary>
    function Write: string;
  end;

implementation

uses
  DelphiDoom.TableExport.DataFormat;

{ TExportDataWriter }

constructor TExportDataWriter.Create(const AThings: IExportThingSource; const AStates: IExportStateSource);
begin
  inherited Create;
  if not Assigned(AThings) then
    raise EArgumentNilException.Create('AThings');
  if not Assigned(AStates) then
    raise EArgumentNilException.Create('AStates');
  FThings := AThings;
  FStates := AStates;
end;

constructor TExportDataWriter.Create(const AThings: IExportThingSource; const AStates: IExportStateSource;
  const ASounds: IExportSoundSource);
begin
  Create(AThings, AStates);
  if not Assigned(ASounds) then
    raise EArgumentNilException.Create('ASounds');
  FSounds := ASounds;
end;

constructor TExportDataWriter.Create(const AThings: IExportThingSource; const AStates: IExportStateSource;
  const ASounds: IExportSoundSource; const AEnums: IExportEnumNames);
begin
  Create(AThings, AStates, ASounds);
  if not Assigned(AEnums) then
    raise EArgumentNilException.Create('AEnums');
  FEnums := AEnums;
end;

procedure TExportDataWriter.WriteLine(const ABuilder: TStringBuilder; const AFields: array of string);
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(AFields) do
  begin
    if LIndex > 0 then
      ABuilder.Append(TExportDataFormat.SEPARATOR);
    ABuilder.Append(AFields[LIndex]);
  end;
  ABuilder.Append(sLineBreak);
end;

procedure TExportDataWriter.WriteSprites(const ABuilder: TStringBuilder);
var
  LIndex: Integer;
begin
  WriteLine(ABuilder, [TExportDataFormat.SECTION_SPRITES, IntToStr(FStates.SpriteCount)]);
  for LIndex := 0 to FStates.SpriteCount - 1 do
    WriteLine(ABuilder, [TExportDataFormat.Encode(FStates.SpriteName(LIndex))]);
end;

procedure TExportDataWriter.WriteStates(const ABuilder: TStringBuilder);
var
  LFields: TArray<string>;
  LRow: TArray<string>;
  LField: TExportStateField;
  LIndex: Integer;
  LCount: Integer;
  LState: TExportState;
begin
  WriteLine(ABuilder, [TExportDataFormat.SECTION_STATES, IntToStr(FStates.Count), IntToStr(FStates.NameCount)]);
  LFields := [TExportDataFormat.COLUMNS, TExportDataFormat.COLUMN_STATE_NAME, TExportDataFormat.COLUMN_SPRITE_NAME];
  for LField := Low(TExportStateField) to High(TExportStateField) do
    LFields := LFields + [TExportDataFormat.StateFieldName(LField)];
  LFields := LFields + [TExportDataFormat.COLUMN_HAS_ACTION, TExportDataFormat.COLUMN_ACTION,
    TExportDataFormat.COLUMN_HAS_PARAMS, TExportDataFormat.COLUMN_PARAMS];
  WriteLine(ABuilder, LFields);
  // A record has the fields of the line of the columns without the word COLUMNS
  SetLength(LRow, Length(LFields) - 1);
  for LIndex := 0 to FStates.Count - 1 do
  begin
    LState := FStates.Get(LIndex);
    LCount := 0;
    if LIndex < FStates.NameCount then
      LRow[LCount] := TExportDataFormat.Encode(FStates.StateName(LIndex))
    else
      LRow[LCount] := '';
    Inc(LCount);
    LRow[LCount] := TExportDataFormat.Encode(LState.SpriteName);
    Inc(LCount);
    for LField := Low(TExportStateField) to High(TExportStateField) do
    begin
      LRow[LCount] := IntToStr(LState.Numbers[LField]);
      Inc(LCount);
    end;
    LRow[LCount] := TExportDataFormat.BooleanText(LState.HasAction);
    LRow[LCount + 1] := TExportDataFormat.Encode(LState.ActionName);
    LRow[LCount + 2] := TExportDataFormat.BooleanText(LState.HasParams);
    LRow[LCount + 3] := TExportDataFormat.Encode(LState.Params);
    WriteLine(ABuilder, LRow);
  end;
end;

procedure TExportDataWriter.WriteThings(const ABuilder: TStringBuilder);
var
  LFields: TArray<string>;
  LRow: TArray<string>;
  LField: TExportThingField;
  LText: TExportThingText;
  LIndex: Integer;
  LCount: Integer;
  LThing: TExportThing;
begin
  WriteLine(ABuilder, [TExportDataFormat.SECTION_THINGS, IntToStr(FThings.Count)]);
  LFields := [TExportDataFormat.COLUMNS];
  for LText := Low(TExportThingText) to High(TExportThingText) do
    LFields := LFields + [TExportDataFormat.ThingTextName(LText)];
  for LField := Low(TExportThingField) to High(TExportThingField) do
    LFields := LFields + [TExportDataFormat.ThingFieldName(LField)];
  WriteLine(ABuilder, LFields);
  SetLength(LRow, Length(LFields) - 1);
  for LIndex := 0 to FThings.Count - 1 do
  begin
    LThing := FThings.Get(LIndex);
    LCount := 0;
    for LText := Low(TExportThingText) to High(TExportThingText) do
    begin
      LRow[LCount] := TExportDataFormat.Encode(LThing.Texts[LText]);
      Inc(LCount);
    end;
    for LField := Low(TExportThingField) to High(TExportThingField) do
    begin
      LRow[LCount] := IntToStr(LThing.Numbers[LField]);
      Inc(LCount);
    end;
    WriteLine(ABuilder, LRow);
  end;
end;

procedure TExportDataWriter.WriteSounds(const ABuilder: TStringBuilder);
var
  LFields: TArray<string>;
  LRow: TArray<string>;
  LField: TExportSoundField;
  LText: TExportSoundText;
  LIndex: Integer;
  LCount: Integer;
  LSound: TExportSound;
begin
  WriteLine(ABuilder, [TExportDataFormat.SECTION_SOUNDS, IntToStr(FSounds.SoundCount)]);
  LFields := [TExportDataFormat.COLUMNS];
  for LText := Low(TExportSoundText) to High(TExportSoundText) do
    LFields := LFields + [TExportDataFormat.SoundTextName(LText)];
  for LField := Low(TExportSoundField) to High(TExportSoundField) do
    LFields := LFields + [TExportDataFormat.SoundFieldName(LField)];
  WriteLine(ABuilder, LFields);
  SetLength(LRow, Length(LFields) - 1);
  for LIndex := 0 to FSounds.SoundCount - 1 do
  begin
    LSound := FSounds.Sound(LIndex);
    LCount := 0;
    for LText := Low(TExportSoundText) to High(TExportSoundText) do
    begin
      LRow[LCount] := TExportDataFormat.Encode(LSound.Texts[LText]);
      Inc(LCount);
    end;
    for LField := Low(TExportSoundField) to High(TExportSoundField) do
    begin
      LRow[LCount] := IntToStr(LSound.Numbers[LField]);
      Inc(LCount);
    end;
    WriteLine(ABuilder, LRow);
  end;
end;

procedure TExportDataWriter.WriteMusic(const ABuilder: TStringBuilder);
var
  LFields: TArray<string>;
  LRow: TArray<string>;
  LText: TExportMusicText;
  LIndex: Integer;
  LMusic: TExportMusic;
begin
  WriteLine(ABuilder, [TExportDataFormat.SECTION_MUSIC, IntToStr(FSounds.MusicCount)]);
  LFields := [TExportDataFormat.COLUMNS];
  for LText := Low(TExportMusicText) to High(TExportMusicText) do
    LFields := LFields + [TExportDataFormat.MusicTextName(LText)];
  WriteLine(ABuilder, LFields);
  SetLength(LRow, Length(LFields) - 1);
  for LIndex := 0 to FSounds.MusicCount - 1 do
  begin
    LMusic := FSounds.Music(LIndex);
    for LText := Low(TExportMusicText) to High(TExportMusicText) do
      LRow[Ord(LText)] := TExportDataFormat.Encode(LMusic.Texts[LText]);
    WriteLine(ABuilder, LRow);
  end;
end;

procedure TExportDataWriter.WriteNames(const ABuilder: TStringBuilder);
var
  LKind: TExportEnum;
  LIndex: Integer;
begin
  for LKind := Low(TExportEnum) to High(TExportEnum) do
  begin
    if FEnums.Count(LKind) <= 0 then
      Continue;
    WriteLine(ABuilder, [TExportDataFormat.SECTION_NAMES, TExportDataFormat.EnumKindName(LKind),
      IntToStr(FEnums.Count(LKind))]);
    for LIndex := 0 to FEnums.Count(LKind) - 1 do
      WriteLine(ABuilder, [TExportDataFormat.Encode(FEnums.Name(LKind, LIndex))]);
  end;
end;

function TExportDataWriter.Write: string;
var
  LBuilder: TStringBuilder;
begin
  LBuilder := TStringBuilder.Create;
  try
    WriteLine(LBuilder, [TExportDataFormat.SIGNATURE, IntToStr(TExportDataFormat.VERSION)]);
    WriteSprites(LBuilder);
    WriteStates(LBuilder);
    WriteThings(LBuilder);
    if Assigned(FSounds) then
    begin
      WriteSounds(LBuilder);
      WriteMusic(LBuilder);
    end;
    if Assigned(FEnums) then
      WriteNames(LBuilder);
    WriteLine(LBuilder, [TExportDataFormat.FINISH]);
    Result := LBuilder.ToString;
  finally
    LBuilder.Free;
  end;
end;

end.
