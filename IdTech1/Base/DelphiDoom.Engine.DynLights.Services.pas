{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - what the dynamic lights library asks of the game       }
{  Copyright (C) 2004-2023 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.DynLights.Services;

{$I Doom32.inc}

interface

uses
  DelphiDoom.DynLights.Intf,
  DelphiDoom.MathCore.Intf,
  DelphiDoom.Scanner.Preprocessor.Intf,
  DelphiDoom.Pak.Intf,
  DelphiDoom.Engine.Wad.Lumps.Intf;

type
  /// <summary>
  ///   The questions of the parser of LIGHTDEF/GLDEFS, answered by the game: the random bytes of the
  ///   animation, the numbers of objects and sprites, the table of the states (where the lights
  ///   are attached), the texts of the WAD and PAK lumps and the script preprocessor.
  ///   One class for several small interfaces: each user of the library sees only its own
  /// </summary>
  TEngineDynLightServices = class(TInterfacedObject, IDynLightRandom, IDynLightObjectResolver,
    IDynLightSpriteResolver, IDynLightStateTable, IDynLightTextSource, IDynLightTextFilter)
  private
    // JVAL: random index for the light animation, don't bother resetting it
    FRandomIndex: Integer;
    FPreprocessor: IScriptTextPreprocessor;
    FRandom: IGameRandom;
    FPakFiles: IPakFileSystem;
    FLumps: IEngineLumps;
  public
    /// <summary>
    ///   Keeps the script preprocessor (APreprocessor), the PAK file system (APakFiles), the generator of the
    ///   animation bytes (ARandom) and the WAD lumps (ALumps). Raises EArgumentNilException when any of them is nil.
    /// </summary>
    /// <param name="APreprocessor">The script preprocessor of Filter (includes, directives, defines)</param>
    /// <param name="APakFiles">The PAK file system that has the GLDEFS and LIGHTDEF files</param>
    /// <param name="ARandom">The generator of the animation bytes (NextWithIndex)</param>
    /// <param name="ALumps">The lumps of the loaded WADs</param>
    constructor Create(const APreprocessor: IScriptTextPreprocessor; const APakFiles: IPakFileSystem;
      const ARandom: IGameRandom; const ALumps: IEngineLumps);
    /// <summary>
    ///   Returns the next random byte for the light animation, taken from the game generator with a private index
    ///   (FRandomIndex) that is not reset between calls.
    /// </summary>
    function NextByte: Integer;
    /// <summary>
    ///   Returns the mobjinfo number for the object named AUpperName using Info_GetMobjNumForName of the info tables
    ///   (negative when it is not found).
    /// </summary>
    function ObjectForName(const AUpperName: string): Integer;
    /// <summary>
    ///   Returns the sprite number for AUpperName with Info_CheckSpriteNumForName, which does not stop the game when
    ///   the sprite is unknown.
    /// </summary>
    function SpriteForName(const AUpperName: string): Integer;
    /// <summary>
    ///   Returns numstates, the number of entries of the engine state table.
    /// </summary>
    function StateCount: Integer;
    /// <summary>
    ///   Returns the sprite number stored in states[AState] of the engine state table.
    /// </summary>
    function SpriteOf(AState: Integer): Integer;
    /// <summary>
    ///   Returns the frame number of states[AState], with the full bright and flag bits removed (mask FF_FRAMEMASK).
    /// </summary>
    function FrameOf(AState: Integer): Integer;
    /// <summary>
    ///   Returns the numbers of all the states reachable from the object AObject (Info_GetStatesForMobjInfo), or an
    ///   empty array when AObject is negative. The temporary list is freed here.
    /// </summary>
    function StatesOfObject(AObject: Integer): TArray<Integer>;
    /// <summary>
    ///   Tells whether states[AState] already has a list of dynamic lights attached (its dlights field is not nil).
    /// </summary>
    function HasLights(AState: Integer): Boolean;
    /// <summary>
    ///   Attaches a new empty list of dynamic lights (T2DNumberList) to states[AState], replacing the dlights field
    ///   without freeing a previous list.
    /// </summary>
    procedure CreateLights(AState: Integer);
    /// <summary>
    ///   Deletes from the light list of states[AState] every entry registered for the object AObject, scanning
    ///   backwards. The list must exist.
    /// </summary>
    procedure RemoveLightsOfObject(AState, AObject: Integer);
    /// <summary>
    ///   Appends the pair (AObject, ALight) to the light list of states[AState]. The list must have been created with
    ///   CreateLights.
    /// </summary>
    procedure AddLight(AState, AObject, ALight: Integer);
    /// <summary>
    ///   Returns the text of every lump named AName in the loaded WADs, one string per lump in lump order (they are
    ///   not joined), or an empty array when none exists.
    /// </summary>
    function WadLumpTexts(const AName: string): TArray<string>;
    /// <summary>
    ///   Returns the texts of the files AFileName found by the PAK file system (GLDEFS or LIGHTDEF files in PAK or
    ///   folders).
    /// </summary>
    function PakTexts(const AFileName: string): TArray<string>;
    /// <summary>
    ///   Preprocesses AText with the script preprocessor (includes, directives, defines, second flag False) before
    ///   the light parser reads it.
    /// </summary>
    function Filter(const AText: string): string;
  end;

implementation

uses
  d_delphi,
  info,
  info_common,
  System.SysUtils,
  p_pspr;

const
  SPreprocessorMissing = 'TEngineDynLightServices: the preprocessor is nil';
  SRandomMissing = 'TEngineDynLightServices: the random generator is nil';
  SPakFilesMissing = 'TEngineDynLightServices: the PAK file system is nil';

{ TEngineDynLightServices }

constructor TEngineDynLightServices.Create(const APreprocessor: IScriptTextPreprocessor;
  const APakFiles: IPakFileSystem; const ARandom: IGameRandom; const ALumps: IEngineLumps);
begin
  inherited Create;
  if not Assigned(APreprocessor) then
    raise EArgumentNilException.Create(SPreprocessorMissing);
  if not Assigned(APakFiles) then
    raise EArgumentNilException.Create(SPakFilesMissing);
  if not Assigned(ARandom) then
    raise EArgumentNilException.Create(SRandomMissing);
  if not Assigned(ALumps) then
    raise EArgumentNilException.Create('ALumps');
  FPreprocessor := APreprocessor;
  FPakFiles := APakFiles;
  FRandom := ARandom;
  FLumps := ALumps;
end;

function TEngineDynLightServices.NextByte: Integer;
begin
  Result := FRandom.NextWithIndex(FRandomIndex);
end;

function TEngineDynLightServices.ObjectForName(const AUpperName: string): Integer;
begin
  Result := TInfoCommonRoutines.Info_GetMobjNumForName(AUpperName);
end;

function TEngineDynLightServices.SpriteForName(const AUpperName: string): Integer;
begin
  Result := TInfoCommonRoutines.Info_CheckSpriteNumForName(AUpperName);
end;

function TEngineDynLightServices.StateCount: Integer;
begin
  Result := TInfoRoutines.numstates;
end;

function TEngineDynLightServices.SpriteOf(AState: Integer): Integer;
begin
  Result := TInfoRoutines.states[AState].sprite;
end;

function TEngineDynLightServices.FrameOf(AState: Integer): Integer;
begin
  Result := TInfoRoutines.states[AState].frame and FF_FRAMEMASK;
end;

function TEngineDynLightServices.StatesOfObject(AObject: Integer): TArray<Integer>;
var
  LList: TDNumberList;
  LIndex: Integer;
begin
  Result := nil;
  if AObject < 0 then
    Exit;
  LList := TInfoCommonRoutines.Info_GetStatesForMobjInfo(AObject);
  try
    SetLength(Result, LList.Count);
    for LIndex := 0 to LList.Count - 1 do
      Result[LIndex] := LList[LIndex];
  finally
    LList.Free;
  end;
end;

function TEngineDynLightServices.HasLights(AState: Integer): Boolean;
begin
  Result := Assigned(TInfoRoutines.states[AState].dlights);
end;

procedure TEngineDynLightServices.CreateLights(AState: Integer);
begin
  TInfoRoutines.states[AState].dlights := T2DNumberList.Create;
end;

procedure TEngineDynLightServices.RemoveLightsOfObject(AState, AObject: Integer);
var
  LIndex: Integer;
begin
  for LIndex := TInfoRoutines.states[AState].dlights.Count - 1 downto 0 do
    if TInfoRoutines.states[AState].dlights[LIndex].num1 = AObject then
      TInfoRoutines.states[AState].dlights.Delete(LIndex);
end;

procedure TEngineDynLightServices.AddLight(AState, AObject, ALight: Integer);
begin
  TInfoRoutines.states[AState].dlights.Add(AObject, ALight);
end;

function TEngineDynLightServices.WadLumpTexts(const AName: string): TArray<string>;
var
  LIndex: Integer;
begin
  // one text for each lump of that name, they are not joined
  Result := nil;
  for LIndex := 0 to FLumps.Count - 1 do
    if FLumps.NameOf(LIndex) = AName then
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := FLumps.TextOf(LIndex);
    end;
end;

function TEngineDynLightServices.PakTexts(const AFileName: string): TArray<string>;
begin
  Result := FPakFiles.Texts(AFileName);
end;

function TEngineDynLightServices.Filter(const AText: string): string;
begin
  Result := FPreprocessor.Preprocess(AText, False);
end;

end.
