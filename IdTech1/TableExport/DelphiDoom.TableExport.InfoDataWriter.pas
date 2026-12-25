{******************************************************************************}
{                                                                              }
{  DelphiDoom: TableExport library - the tables as a generated Pascal unit     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.TableExport.InfoDataWriter;

{$I DelphiDoom.TableExport.inc}

interface

uses
  System.Classes, DelphiDoom.TableExport.Types, DelphiDoom.TableExport.Intf, DelphiDoom.TableExport.Profile,
  DelphiDoom.TableExport.InfoDataProfile;

type
  /// <summary>
  ///   Writes the sprites, states, things, sounds and songs of a game as the typed constants of a Pascal
  ///   unit, one record per line (issue #272, slice 4 of docs\TABELLE_INFO.md). The values are numbers,
  ///   or "n * FRACUNIT" for fixed point, so the compiler is the only one that evaluates them. A field
  ///   that is zero or empty is left out (a typed record constant fills it with zero). The fields that
  ///   the model of the tables has not (params, owners, dlights, voxels, args) stay empty: the built in
  ///   tables have none of them. The actions of the states are names, in a table of their own (issue #272,
  ///   slice 6): the engine finds the handlers in the registry of the actions when it starts the tables
  /// </summary>
  TExportInfoDataWriter = class(TInterfacedObject, IExportInfoDataWriter)
  strict private
    FProfile: TExportProfile;
    FDataProfile: TExportInfoDataProfile;
    FThings: IExportThingSource;
    FStates: IExportStateSource;
    FSounds: IExportSoundSource;
    FEnums: IExportEnumNames;
    function IsUnsigned(const AName: string): Boolean;
    function NumberText(const AName: string; AValue: Integer): string;
    function ThingValue(const ALine: TExportPascalLine; const AThing: TExportThing;
      out AIsZero: Boolean): string;
    function StateValue(const ALine: TExportPascalLine; const AState: TExportState; out AIsZero: Boolean): string;
    function SoundValue(const ALine: TExportInfoDataLine; const ASound: TExportSound;
      AIndex: Integer; out AIsZero: Boolean): string;
    function MusicValue(const ALine: TExportInfoDataLine; const AMusic: TExportMusic; out AIsZero: Boolean): string;
    procedure WriteHeader(const ALines: TStrings; const AUnitName, ASourceName: string);
    procedure WriteSprites(const ALines: TStrings);
    procedure WriteStates(const ALines: TStrings);
    procedure WriteStateActions(const ALines: TStrings);
    function StateNameOf(AIndex: Integer): string;
    class function IsNullAction(const AName: string): Boolean; static;
    procedure WriteThings(const ALines: TStrings);
    procedure WriteSounds(const ALines: TStrings);
    procedure WriteMusic(const ALines: TStrings);
    procedure WriteEnumCheck(const ALines: TStrings; AKind: TExportEnum; const ASourceName: string);
    procedure WriteEnumChecks(const ALines: TStrings; const ASourceName: string);
  public
    /// <exception cref="EArgumentNilException">A source is nil</exception>
    /// <summary>A writer of the tables of a game; ADataProfile has the shape of its sound and song records</summary>
    constructor Create(const AProfile: TExportProfile; const ADataProfile: TExportInfoDataProfile;
      const AThings: IExportThingSource; const AStates: IExportStateSource;
      const ASounds: IExportSoundSource); overload;
    /// <summary>
    ///   A writer that adds, after implementation, a compiler check for every enumeration that AEnums names
    ///   among states, sprites, things, sounds, songs, genders and render styles (issue #272, slice 7): every
    ///   value must have the ordinal of its name in the data file and the last value must be the count, so an
    ///   enumeration of info_h or sounddata in another order does not compile
    /// </summary>
    /// <exception cref="EArgumentNilException">A source is nil</exception>
    constructor Create(const AProfile: TExportProfile; const ADataProfile: TExportInfoDataProfile;
      const AThings: IExportThingSource; const AStates: IExportStateSource; const ASounds: IExportSoundSource;
      const AEnums: IExportEnumNames); overload;
    /// <summary>The text of the unit AUnitName; ASourceName is the file the tables come from (it goes in the header)</summary>
    function Write(const AUnitName, ASourceName: string): string;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.TableExport.Text;

resourcestring
  SInfoDataParams = 'state %d has a list of arguments: the built in tables have none';
  SInfoDataActionName = 'state %d has an action with no name: the engine could not find its handler';
  SInfoDataNameWithoutAction = 'state %d has the name of the action %s but no action';
  SInfoDataLink = 'sound %d links to %d, that is out of the table';
  SInfoDataSpriteIndex = 'state %d has the sprite %d, that is out of the table of the sprites';

const
  EOL = #13#10;
  PREFIX = 'DG_';
  PER_LINE = 10;
  /// <summary>The longest line of a compiler check (S17 of docs\STILE.md)</summary>
  CHECK_LINE_LENGTH = 116;
  /// <summary>The enumerations that the generated unit checks: the data of the unit uses them</summary>
  CHECKED_ENUMS: array[0..6] of TExportEnum = (eeState, eeSprite, eeMobj, eeSound, eeMusic, eeGender,
    eeRenderStyle);
  /// <summary>The Pascal type of each enumeration, the same in the four games</summary>
  ENUM_TYPE_NAMES: array[TExportEnum] of string = ('statenum_t', 'spritenum_t', 'sfxenum_t', 'mobjtype_t',
    'gender_t', 'mobjrenderstyle_t', 'weapontype_t', 'pclass_t', 'ammotype_t', 'musicenum_t');

{ TExportInfoDataWriter }

constructor TExportInfoDataWriter.Create(const AProfile: TExportProfile;
  const ADataProfile: TExportInfoDataProfile; const AThings: IExportThingSource;
  const AStates: IExportStateSource; const ASounds: IExportSoundSource);
begin
  inherited Create;
  if not Assigned(AThings) then
    raise EArgumentNilException.Create('AThings');
  if not Assigned(AStates) then
    raise EArgumentNilException.Create('AStates');
  if not Assigned(ASounds) then
    raise EArgumentNilException.Create('ASounds');
  FProfile := AProfile;
  FDataProfile := ADataProfile;
  FThings := AThings;
  FStates := AStates;
  FSounds := ASounds;
end;

constructor TExportInfoDataWriter.Create(const AProfile: TExportProfile;
  const ADataProfile: TExportInfoDataProfile; const AThings: IExportThingSource;
  const AStates: IExportStateSource; const ASounds: IExportSoundSource; const AEnums: IExportEnumNames);
begin
  Create(AProfile, ADataProfile, AThings, AStates, ASounds);
  if not Assigned(AEnums) then
    raise EArgumentNilException.Create('AEnums');
  FEnums := AEnums;
end;

function TExportInfoDataWriter.IsUnsigned(const AName: string): Boolean;
var
  LName: string;
begin
  for LName in FDataProfile.UnsignedFields do
    if SameText(LName, AName) then
      Exit(True);
  Result := False;
end;

function TExportInfoDataWriter.NumberText(const AName: string; AValue: Integer): string;
begin
  if IsUnsigned(AName) then
    Result := UIntToStr(Cardinal(AValue))
  else
    Result := IntToStr(AValue);
end;

function TExportInfoDataWriter.ThingValue(const ALine: TExportPascalLine; const AThing: TExportThing;
  out AIsZero: Boolean): string;
var
  LNumber: Integer;
begin
  if ALine.Kind = pkText then
  begin
    AIsZero := AThing.Texts[TExportThingText(ALine.Index)] = '';
    Exit('''' + TExportText.PascalEscape(AThing.Texts[TExportThingText(ALine.Index)]) + '''');
  end;
  LNumber := AThing.Numbers[TExportThingField(ALine.Index)];
  AIsZero := LNumber = 0;
  case ALine.Kind of
    pkFixed:
      if (Abs(LNumber) < EXPORT_FRACUNIT) or (LNumber mod EXPORT_FRACUNIT <> 0) then
        Result := IntToStr(LNumber)
      else if LNumber = EXPORT_FRACUNIT then
        Result := 'FRACUNIT'
      else if LNumber = -EXPORT_FRACUNIT then
        Result := '-FRACUNIT'
      else
        Result := IntToStr(LNumber div EXPORT_FRACUNIT) + ' * FRACUNIT';
    pkGender:
      Result := 'gender_t(' + IntToStr(LNumber) + ')';
    pkRenderStyle:
      Result := 'mobjrenderstyle_t(' + IntToStr(LNumber) + ')';
  else
    Result := NumberText(ALine.Name, LNumber);
  end;
end;

function TExportInfoDataWriter.StateValue(const ALine: TExportPascalLine; const AState: TExportState;
  out AIsZero: Boolean): string;
var
  LNumber: Integer;
begin
  LNumber := AState.Numbers[TExportStateField(ALine.Index)];
  AIsZero := LNumber = 0;
  if ALine.Kind = pkNextState then
    Result := 'statenum_t(' + IntToStr(LNumber) + ')'
  else
    Result := IntToStr(LNumber);
end;

function TExportInfoDataWriter.SoundValue(const ALine: TExportInfoDataLine; const ASound: TExportSound;
  AIndex: Integer; out AIsZero: Boolean): string;
var
  LNumber: Integer;
begin
  AIsZero := False;
  case ALine.Kind of
    idText:
      begin
        Result := '''' + TExportText.PascalEscape(ASound.Texts[TExportSoundText(ALine.Index)]) + '''';
        AIsZero := ASound.Texts[TExportSoundText(ALine.Index)] = '';
      end;
    idBoolean:
      begin
        AIsZero := ASound.Numbers[TExportSoundField(ALine.Index)] = 0;
        if AIsZero then
          Result := 'false'
        else
          Result := 'true';
      end;
    idLink:
      begin
        LNumber := ASound.Numbers[sdLink];
        AIsZero := LNumber = -1;
        if LNumber = -1 then
          Result := 'nil'
        else if (LNumber < 0) or (LNumber >= FSounds.SoundCount) then
          raise ETableExportException.CreateFmt(SInfoDataLink, [AIndex, LNumber])
        else
          Result := '@' + PREFIX + 'sfx[' + IntToStr(LNumber) + ']';
      end;
    idFixed:
      Result := ALine.Fixed;
  else
    LNumber := ASound.Numbers[TExportSoundField(ALine.Index)];
    AIsZero := LNumber = 0;
    Result := IntToStr(LNumber);
  end;
end;

function TExportInfoDataWriter.MusicValue(const ALine: TExportInfoDataLine; const AMusic: TExportMusic;
  out AIsZero: Boolean): string;
begin
  AIsZero := AMusic.Texts[TExportMusicText(ALine.Index)] = '';
  Result := '''' + TExportText.PascalEscape(AMusic.Texts[TExportMusicText(ALine.Index)]) + '''';
end;

procedure TExportInfoDataWriter.WriteHeader(const ALines: TStrings; const AUnitName, ASourceName: string);
begin
  ALines.Add('//------------------------------------------------------------------------------');
  ALines.Add('//  DelphiDoom: ' + FProfile.GameName + ' - the tables of information as data');
  ALines.Add('//  Generated by GeneraInfoData from ' + ASourceName + ' (issue #272, slice 4):');
  ALines.Add('//  do not edit it by hand, change the data file and generate the unit again');
  ALines.Add('//');
  ALines.Add('//  Licensed under the GNU General Public License, version 2 or later');
  ALines.Add('//------------------------------------------------------------------------------');
  ALines.Add('');
  ALines.Add('unit ' + AUnitName + ';');
  ALines.Add('');
  ALines.Add('{$I Doom32.inc}');
  ALines.Add('');
  ALines.Add('interface');
  ALines.Add('');
  ALines.Add('uses');
  ALines.Add('  m_fixed,');
  ALines.Add('  r_renderstyle,');
  ALines.Add('  p_gender,');
  ALines.Add('  info_h,');
  ALines.Add('  sounddata;');
  ALines.Add('');
  ALines.Add('const');
  ALines.Add('  ' + PREFIX + 'NUMSPRITES = ' + IntToStr(FStates.SpriteCount) + ';');
  ALines.Add('  ' + PREFIX + 'NUMSTATES = ' + IntToStr(FStates.Count) + ';');
  ALines.Add('  ' + PREFIX + 'NUMMOBJTYPES = ' + IntToStr(FThings.Count) + ';');
  ALines.Add('  ' + PREFIX + 'NUMSFX = ' + IntToStr(FSounds.SoundCount) + ';');
  ALines.Add('  ' + PREFIX + 'NUMMUSIC = ' + IntToStr(FSounds.MusicCount) + ';');
  ALines.Add('');
end;

procedure TExportInfoDataWriter.WriteSprites(const ALines: TStrings);
var
  LIndex: Integer;
  LLine: string;
begin
  ALines.Add('const');
  ALines.Add('  ' + PREFIX + 'sprnames: array[0..' + PREFIX + 'NUMSPRITES - 1] of string[4] = (');
  LLine := '';
  for LIndex := 0 to FStates.SpriteCount - 1 do
  begin
    LLine := LLine + '''' + FStates.SpriteName(LIndex) + '''';
    if LIndex < FStates.SpriteCount - 1 then
      LLine := LLine + ',';
    if (LIndex mod PER_LINE = PER_LINE - 1) or (LIndex = FStates.SpriteCount - 1) then
    begin
      ALines.Add('    ' + LLine);
      LLine := '';
    end
    else
      LLine := LLine + ' ';
  end;
  ALines.Add('  );');
  ALines.Add('');
end;

procedure TExportInfoDataWriter.WriteStates(const ALines: TStrings);
var
  LIndex: Integer;
  LState: TExportState;
  LLine: TExportPascalLine;
  LText: string;
  LValue: string;
  LIsZero: Boolean;
  LName: string;
begin
  ALines.Add('const');
  ALines.Add('  ' + PREFIX + 'states: array[0..' + PREFIX + 'NUMSTATES - 1] of state_t = (');
  for LIndex := 0 to FStates.Count - 1 do
  begin
    LState := FStates.Get(LIndex);
    if LState.HasParams then
      raise ETableExportException.CreateFmt(SInfoDataParams, [LIndex]);
    if LState.HasAction and IsNullAction(LState.ActionName) then
      raise ETableExportException.CreateFmt(SInfoDataActionName, [LIndex]);
    if not LState.HasAction and not IsNullAction(LState.ActionName) then
      raise ETableExportException.CreateFmt(SInfoDataNameWithoutAction, [LIndex, LState.ActionName]);
    if (LState.Numbers[sfSprite] < 0) or (LState.Numbers[sfSprite] >= FStates.SpriteCount) then
      raise ETableExportException.CreateFmt(SInfoDataSpriteIndex, [LIndex, LState.Numbers[sfSprite]]);
    LText := '';
    for LLine in FProfile.PascalStateLines do
    begin
      if LLine.Kind = pkAction then
        Continue;
      LValue := StateValue(LLine, LState, LIsZero);
      // the first field is always there: a record constant needs at least one
      if LIsZero and (LText <> '') then
        Continue;
      if LText <> '' then
        LText := LText + '; ';
      LText := LText + LLine.Name + ': ' + LValue;
    end;
    if LState.Numbers[sfMbf21Bits] <> 0 then
      LText := LText + '; mbf21bits: ' + IntToStr(LState.Numbers[sfMbf21Bits]);
    LName := StateNameOf(LIndex);
    if LIndex < FStates.Count - 1 then
      ALines.Add('    (' + LText + '), // ' + LName)
    else
      ALines.Add('    (' + LText + ') // ' + LName);
  end;
  ALines.Add('  );');
  ALines.Add('');
end;

procedure TExportInfoDataWriter.WriteStateActions(const ALines: TStrings);
var
  LIndex: Integer;
  LActions: TArray<Integer>;
  LCount: Integer;
  LText: string;
begin
  SetLength(LActions, FStates.Count);
  LCount := 0;
  for LIndex := 0 to FStates.Count - 1 do
    if FStates.Get(LIndex).HasAction then
    begin
      LActions[LCount] := LIndex;
      Inc(LCount);
    end;
  ALines.Add('const');
  ALines.Add('  ' + PREFIX + 'NUMSTATEACTIONS = ' + IntToStr(LCount) + ';');
  ALines.Add('');
  ALines.Add('type');
  ALines.Add('  /// <summary>The action of a state, by the name that the registry of the actions has</summary>');
  ALines.Add('  TInfoDataStateAction = record');
  ALines.Add('    State: Integer;');
  ALines.Add('    Name: string;');
  ALines.Add('  end;');
  ALines.Add('');
  // an array constant can not be empty: a table with no actions has only the count
  if LCount = 0 then
    Exit;
  ALines.Add('const');
  ALines.Add('  ' + PREFIX + 'stateactions: array[0..' + PREFIX + 'NUMSTATEACTIONS - 1] of TInfoDataStateAction = (');
  for LIndex := 0 to LCount - 1 do
  begin
    LText := '    (State: ' + IntToStr(LActions[LIndex]) + '; Name: ''' +
      TExportText.PascalEscape(FStates.Get(LActions[LIndex]).ActionName) + ''')';
    if LIndex < LCount - 1 then
      LText := LText + ',';
    ALines.Add(LText + ' // ' + StateNameOf(LActions[LIndex]));
  end;
  ALines.Add('  );');
  ALines.Add('');
end;

function TExportInfoDataWriter.StateNameOf(AIndex: Integer): string;
begin
  if AIndex < FStates.NameCount then
    Result := FStates.StateName(AIndex)
  else
    Result := '#' + IntToStr(AIndex);
end;

class function TExportInfoDataWriter.IsNullAction(const AName: string): Boolean;
begin
  // a state with no action has the name of the null action, NULL
  Result := (AName = '') or SameText(AName, 'NULL');
end;

procedure TExportInfoDataWriter.WriteThings(const ALines: TStrings);
var
  LIndex: Integer;
  LThing: TExportThing;
  LLine: TExportPascalLine;
  LText: string;
  LValue: string;
  LIsZero: Boolean;
begin
  ALines.Add('const');
  ALines.Add('  ' + PREFIX + 'mobjinfo: array[0..' + PREFIX + 'NUMMOBJTYPES - 1] of mobjinfo_t = (');
  for LIndex := 0 to FThings.Count - 1 do
  begin
    LThing := FThings.Get(LIndex);
    LText := '';
    for LLine in FProfile.PascalThingLines do
    begin
      LValue := ThingValue(LLine, LThing, LIsZero);
      if LIsZero and (LText <> '') then
        Continue;
      if LText <> '' then
        LText := LText + '; ';
      LText := LText + LLine.Name + ': ' + LValue;
    end;
    if LThing.Numbers[tfMbf21Bits] <> 0 then
      LText := LText + '; mbf21bits: ' + IntToStr(LThing.Numbers[tfMbf21Bits]);
    if LIndex < FThings.Count - 1 then
      ALines.Add('    (' + LText + '), // ' + IntToStr(LIndex))
    else
      ALines.Add('    (' + LText + ') // ' + IntToStr(LIndex));
  end;
  ALines.Add('  );');
  ALines.Add('');
end;

procedure TExportInfoDataWriter.WriteSounds(const ALines: TStrings);
var
  LIndex: Integer;
  LSound: TExportSound;
  LLine: TExportInfoDataLine;
  LText: string;
  LValue: string;
  LIsZero: Boolean;
begin
  ALines.Add('const');
  ALines.Add('  ' + PREFIX + 'sfx: array[0..' + PREFIX + 'NUMSFX - 1] of sfxinfo_t = (');
  for LIndex := 0 to FSounds.SoundCount - 1 do
  begin
    LSound := FSounds.Sound(LIndex);
    LText := '';
    for LLine in FDataProfile.SoundLines do
    begin
      LValue := SoundValue(LLine, LSound, LIndex, LIsZero);
      if LIsZero and (LText <> '') then
        Continue;
      if LText <> '' then
        LText := LText + '; ';
      LText := LText + LLine.Name + ': ' + LValue;
    end;
    if LIndex < FSounds.SoundCount - 1 then
      ALines.Add('    (' + LText + '), // ' + IntToStr(LIndex))
    else
      ALines.Add('    (' + LText + ') // ' + IntToStr(LIndex));
  end;
  ALines.Add('  );');
  ALines.Add('');
end;

procedure TExportInfoDataWriter.WriteMusic(const ALines: TStrings);
var
  LIndex: Integer;
  LMusic: TExportMusic;
  LLine: TExportInfoDataLine;
  LText: string;
  LValue: string;
  LIsZero: Boolean;
begin
  ALines.Add('const');
  ALines.Add('  ' + PREFIX + 'music: array[0..' + PREFIX + 'NUMMUSIC - 1] of musicinfo_t = (');
  for LIndex := 0 to FSounds.MusicCount - 1 do
  begin
    LMusic := FSounds.Music(LIndex);
    LText := '';
    for LLine in FDataProfile.MusicLines do
    begin
      LValue := MusicValue(LLine, LMusic, LIsZero);
      if LIsZero and (LText <> '') then
        Continue;
      if LText <> '' then
        LText := LText + '; ';
      LText := LText + LLine.Name + ': ' + LValue;
    end;
    if LIndex < FSounds.MusicCount - 1 then
      ALines.Add('    (' + LText + '), // ' + IntToStr(LIndex))
    else
      ALines.Add('    (' + LText + ') // ' + IntToStr(LIndex));
  end;
  ALines.Add('  );');
  ALines.Add('');
end;

procedure TExportInfoDataWriter.WriteEnumCheck(const ALines: TStrings; AKind: TExportEnum;
  const ASourceName: string);
var
  LTerms: TArray<string>;
  LIndex: Integer;
  LLine: string;
  LText: string;
begin
  SetLength(LTerms, FEnums.Count(AKind) + 1);
  for LIndex := 0 to FEnums.Count(AKind) - 1 do
    LTerms[LIndex] := '(Ord(' + FEnums.Name(AKind, LIndex) + ') <> ' + IntToStr(LIndex) + ')';
  // the last value is the count (DO_NUMSTATES, NUMGENDERS...): a value added at the end is a difference too
  LTerms[High(LTerms)] := '(Ord(High(' + ENUM_TYPE_NAMES[AKind] + ')) <> ' + IntToStr(FEnums.Count(AKind)) + ')';
  LLine := '{$IF ';
  for LIndex := 0 to High(LTerms) do
  begin
    LText := LTerms[LIndex];
    if LIndex < High(LTerms) then
      LText := LText + ' or'
    else
      LText := LText + '}';
    if (LLine <> '{$IF ') and (LLine <> '  ') and (Length(LLine) + 1 + Length(LText) > CHECK_LINE_LENGTH) then
    begin
      ALines.Add(LLine);
      LLine := '  ';
    end;
    if (LLine <> '{$IF ') and (LLine <> '  ') then
      LLine := LLine + ' ';
    LLine := LLine + LText;
  end;
  ALines.Add(LLine);
  ALines.Add('{$MESSAGE FATAL ''' + ENUM_TYPE_NAMES[AKind] + ' is not the enumeration of ' + ASourceName +
    ': generate the unit again''}');
  ALines.Add('{$IFEND}');
  ALines.Add('');
end;

procedure TExportInfoDataWriter.WriteEnumChecks(const ALines: TStrings; const ASourceName: string);
var
  LKind: TExportEnum;
begin
  ALines.Add('// The data of this unit uses the enumerations of info_h and sounddata by ordinal (issue #272, slice 7):');
  ALines.Add('// an enumeration that is not the one of the data file, in the same order, must not compile');
  for LKind in CHECKED_ENUMS do
    if FEnums.Count(LKind) > 0 then
      WriteEnumCheck(ALines, LKind, ASourceName);
end;

function TExportInfoDataWriter.Write(const AUnitName, ASourceName: string): string;
var
  LLines: TStringList;
begin
  LLines := TStringList.Create;
  try
    LLines.LineBreak := EOL;
    WriteHeader(LLines, AUnitName, ASourceName);
    WriteSprites(LLines);
    WriteStates(LLines);
    WriteStateActions(LLines);
    WriteThings(LLines);
    WriteSounds(LLines);
    WriteMusic(LLines);
    LLines.Add('implementation');
    LLines.Add('');
    if Assigned(FEnums) then
      WriteEnumChecks(LLines, ASourceName);
    LLines.Add('end.');
    Result := LLines.Text;
  finally
    LLines.Free;
  end;
end;

end.
