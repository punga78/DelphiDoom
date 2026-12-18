{******************************************************************************}
{                                                                              }
{  DelphiDoom: TableExport library - compares two sets of tables               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.TableExport.DataComparer;

{$I DelphiDoom.TableExport.inc}

interface

uses
  DelphiDoom.TableExport.Types, DelphiDoom.TableExport.Intf;

type
  /// <summary>
  ///   Compares two sets of tables field by field and names the first difference (issue #272): the
  ///   counts, the sprite names, the engine names of the states, every number, the action, the
  ///   parameters and the sprite name of every state, every number and text of every thing. The
  ///   owners of the states are not compared (the engine works them out, the DDTABLES text does not
  ///   keep them)
  /// </summary>
  TExportDataComparer = class
  public
    /// <summary>True if the tables differ; ADifference names the first difference (table, index and field)</summary>
    function FindDifference(const AExpectedThings: IExportThingSource;
      const AExpectedStates: IExportStateSource; const AActualThings: IExportThingSource;
      const AActualStates: IExportStateSource; out ADifference: string): Boolean; overload;
    /// <summary>
    ///   As above and then the sounds and the songs: the counts, every number and text of every sound,
    ///   every text of every song
    /// </summary>
    function FindDifference(const AExpectedThings: IExportThingSource;
      const AExpectedStates: IExportStateSource; const AExpectedSounds: IExportSoundSource;
      const AActualThings: IExportThingSource; const AActualStates: IExportStateSource;
      const AActualSounds: IExportSoundSource; out ADifference: string): Boolean; overload;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.TableExport.DataFormat;

const
  SCompareCount = '%s: %d expected, %d found';
  SCompareField = '%s %d, %s: "%s" expected, "%s" found';
  STableSprites = 'sprites';
  STableStates = 'states';
  STableStateNames = 'states with a name';
  STableThings = 'things';
  STableSounds = 'sounds';
  STableMusic = 'songs';
  SKindSound = 'sound';
  SKindMusic = 'song';
  SKindSprite = 'sprite';
  SKindState = 'state';
  SKindThing = 'thing';

{ TExportDataComparer }

function TExportDataComparer.FindDifference(const AExpectedThings: IExportThingSource;
  const AExpectedStates: IExportStateSource; const AActualThings: IExportThingSource;
  const AActualStates: IExportStateSource; out ADifference: string): Boolean;

  function Differs(const AKind: string; AIndex: Integer; const AField, AExpected, AActual: string): Boolean;
  begin
    Result := AExpected <> AActual;
    if Result then
      ADifference := Format(SCompareField, [AKind, AIndex, AField, AExpected, AActual]);
  end;

  function CountDiffers(const ATable: string; AExpected, AActual: Integer): Boolean;
  begin
    Result := AExpected <> AActual;
    if Result then
      ADifference := Format(SCompareCount, [ATable, AExpected, AActual]);
  end;

var
  LIndex: Integer;
  LExpectedState: TExportState;
  LActualState: TExportState;
  LExpectedThing: TExportThing;
  LActualThing: TExportThing;
  LStateField: TExportStateField;
  LThingField: TExportThingField;
  LThingText: TExportThingText;
begin
  if not Assigned(AExpectedThings) then
    raise EArgumentNilException.Create('AExpectedThings');
  if not Assigned(AExpectedStates) then
    raise EArgumentNilException.Create('AExpectedStates');
  if not Assigned(AActualThings) then
    raise EArgumentNilException.Create('AActualThings');
  if not Assigned(AActualStates) then
    raise EArgumentNilException.Create('AActualStates');
  ADifference := '';
  Result := True;

  if CountDiffers(STableSprites, AExpectedStates.SpriteCount, AActualStates.SpriteCount) then
    Exit;
  for LIndex := 0 to AExpectedStates.SpriteCount - 1 do
    if Differs(SKindSprite, LIndex, TExportDataFormat.COLUMN_SPRITE_NAME, AExpectedStates.SpriteName(LIndex),
      AActualStates.SpriteName(LIndex)) then
      Exit;

  if CountDiffers(STableStates, AExpectedStates.Count, AActualStates.Count) then
    Exit;
  if CountDiffers(STableStateNames, AExpectedStates.NameCount, AActualStates.NameCount) then
    Exit;
  for LIndex := 0 to AExpectedStates.Count - 1 do
  begin
    if (LIndex < AExpectedStates.NameCount) and Differs(SKindState, LIndex, TExportDataFormat.COLUMN_STATE_NAME,
      AExpectedStates.StateName(LIndex), AActualStates.StateName(LIndex)) then
      Exit;
    LExpectedState := AExpectedStates.Get(LIndex);
    LActualState := AActualStates.Get(LIndex);
    for LStateField := Low(TExportStateField) to High(TExportStateField) do
      if Differs(SKindState, LIndex, TExportDataFormat.StateFieldName(LStateField),
        IntToStr(LExpectedState.Numbers[LStateField]), IntToStr(LActualState.Numbers[LStateField])) then
        Exit;
    if Differs(SKindState, LIndex, TExportDataFormat.COLUMN_SPRITE_NAME, LExpectedState.SpriteName,
        LActualState.SpriteName)
      or Differs(SKindState, LIndex, TExportDataFormat.COLUMN_HAS_ACTION,
        TExportDataFormat.BooleanText(LExpectedState.HasAction), TExportDataFormat.BooleanText(LActualState.HasAction))
      or Differs(SKindState, LIndex, TExportDataFormat.COLUMN_ACTION, LExpectedState.ActionName,
        LActualState.ActionName)
      or Differs(SKindState, LIndex, TExportDataFormat.COLUMN_HAS_PARAMS,
        TExportDataFormat.BooleanText(LExpectedState.HasParams), TExportDataFormat.BooleanText(LActualState.HasParams))
      or Differs(SKindState, LIndex, TExportDataFormat.COLUMN_PARAMS, LExpectedState.Params,
        LActualState.Params) then
      Exit;
  end;

  if CountDiffers(STableThings, AExpectedThings.Count, AActualThings.Count) then
    Exit;
  for LIndex := 0 to AExpectedThings.Count - 1 do
  begin
    LExpectedThing := AExpectedThings.Get(LIndex);
    LActualThing := AActualThings.Get(LIndex);
    for LThingText := Low(TExportThingText) to High(TExportThingText) do
      if Differs(SKindThing, LIndex, TExportDataFormat.ThingTextName(LThingText), LExpectedThing.Texts[LThingText],
        LActualThing.Texts[LThingText]) then
        Exit;
    for LThingField := Low(TExportThingField) to High(TExportThingField) do
      if Differs(SKindThing, LIndex, TExportDataFormat.ThingFieldName(LThingField),
        IntToStr(LExpectedThing.Numbers[LThingField]), IntToStr(LActualThing.Numbers[LThingField])) then
        Exit;
  end;

  Result := False;
end;

function TExportDataComparer.FindDifference(const AExpectedThings: IExportThingSource;
  const AExpectedStates: IExportStateSource; const AExpectedSounds: IExportSoundSource;
  const AActualThings: IExportThingSource; const AActualStates: IExportStateSource;
  const AActualSounds: IExportSoundSource; out ADifference: string): Boolean;

  function Differs(const AKind: string; AIndex: Integer; const AField, AExpected, AActual: string): Boolean;
  begin
    Result := AExpected <> AActual;
    if Result then
      ADifference := Format(SCompareField, [AKind, AIndex, AField, AExpected, AActual]);
  end;

  function CountDiffers(const ATable: string; AExpected, AActual: Integer): Boolean;
  begin
    Result := AExpected <> AActual;
    if Result then
      ADifference := Format(SCompareCount, [ATable, AExpected, AActual]);
  end;

var
  LIndex: Integer;
  LSoundField: TExportSoundField;
  LSoundText: TExportSoundText;
  LMusicText: TExportMusicText;
  LExpectedSound: TExportSound;
  LActualSound: TExportSound;
  LExpectedMusic: TExportMusic;
  LActualMusic: TExportMusic;
begin
  if not Assigned(AExpectedSounds) then
    raise EArgumentNilException.Create('AExpectedSounds');
  if not Assigned(AActualSounds) then
    raise EArgumentNilException.Create('AActualSounds');
  Result := FindDifference(AExpectedThings, AExpectedStates, AActualThings, AActualStates, ADifference);
  if Result then
    Exit;
  Result := True;

  if CountDiffers(STableSounds, AExpectedSounds.SoundCount, AActualSounds.SoundCount) then
    Exit;
  for LIndex := 0 to AExpectedSounds.SoundCount - 1 do
  begin
    LExpectedSound := AExpectedSounds.Sound(LIndex);
    LActualSound := AActualSounds.Sound(LIndex);
    for LSoundText := Low(TExportSoundText) to High(TExportSoundText) do
      if Differs(SKindSound, LIndex, TExportDataFormat.SoundTextName(LSoundText), LExpectedSound.Texts[LSoundText],
        LActualSound.Texts[LSoundText]) then
        Exit;
    for LSoundField := Low(TExportSoundField) to High(TExportSoundField) do
      if Differs(SKindSound, LIndex, TExportDataFormat.SoundFieldName(LSoundField),
        IntToStr(LExpectedSound.Numbers[LSoundField]), IntToStr(LActualSound.Numbers[LSoundField])) then
        Exit;
  end;

  if CountDiffers(STableMusic, AExpectedSounds.MusicCount, AActualSounds.MusicCount) then
    Exit;
  for LIndex := 0 to AExpectedSounds.MusicCount - 1 do
  begin
    LExpectedMusic := AExpectedSounds.Music(LIndex);
    LActualMusic := AActualSounds.Music(LIndex);
    for LMusicText := Low(TExportMusicText) to High(TExportMusicText) do
      if Differs(SKindMusic, LIndex, TExportDataFormat.MusicTextName(LMusicText), LExpectedMusic.Texts[LMusicText],
        LActualMusic.Texts[LMusicText]) then
        Exit;
  end;

  Result := False;
end;

end.
