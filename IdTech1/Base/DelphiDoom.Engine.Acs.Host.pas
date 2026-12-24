{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the host of the ACS machine                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}

unit DelphiDoom.Engine.Acs.Host;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Acs.Machine.Types,
  DelphiDoom.Acs.Machine.Intf,
  DelphiDoom.Zone.Intf,
  DelphiDoom.MathCore.Intf;

type
  /// <summary>
  ///   What the scripts of a map ask of the game, answered with the globals of the engine: the
  ///   line specials, the sectors, the lines, the things, the sounds and the messages of the
  ///   player. Lines and activators of the machine are Pline_t and Pmobj_t of the engine
  /// </summary>
  TEngineAcsHost = class(TInterfacedObject, IAcsHost)
  strict private
    FRandom: IGameRandom;
    FZone: IZoneAllocator;
  public
    /// <summary>
    ///   Receives the random generator and the zone allocator and keeps them. NextRandom reads the play series of
    ///   ARandom; AllocateScript takes the script thinkers from AZone. Raises EArgumentNilException when either is
    ///   nil.
    /// </summary>
    /// <param name="ARandom">The generator whose play series NextRandom reads</param>
    /// <param name="AZone">Holds the thinkers of the scripts (PU_LEVSPEC)</param>
    constructor Create(const ARandom: IGameRandom; const AZone: IZoneAllocator);
    /// <summary>
    ///   Returns the engine constant TICRATE, the number of game tics in one second, so the ACS machine can convert
    ///   script delays.
    /// </summary>
    function TicsPerSecond: Integer;
    /// <summary>
    ///   Returns the number of the map being played, read from the game session global (GameMap).
    /// </summary>
    function CurrentMap: Integer;
    /// <summary>
    ///   Returns the tics elapsed since the level started, read from the tick state (LevelTime).
    /// </summary>
    function LevelTime: Integer;
    /// <summary>
    ///   Maps the session globals to the ACS game type: single player when not in a net game, net deathmatch when
    ///   DeathMatch is not 0, otherwise net cooperative.
    /// </summary>
    function GameType: TAcsGameType;
    /// <summary>
    ///   Returns the current skill level of the session as its ordinal number.
    /// </summary>
    function GameSkill: Integer;
    /// <summary>
    ///   Counts the player slots flagged as in game in the session, up to MAXPLAYERS.
    /// </summary>
    function PlayerCount: Integer;
    /// <summary>
    ///   Returns the next value of the play random series of the injected generator, so scripts stay in sync with the
    ///   deterministic game state.
    /// </summary>
    function NextRandom: Integer;
    /// <summary>
    ///   Allocates a zeroed acs_t in the zone (PU_LEVSPEC), sets its thinker function to TH_InterpretACS and adds it
    ///   to the thinker list. Returns the script record that follows the thinker header.
    /// </summary>
    function AllocateScript: PAcsScript;
    /// <summary>
    ///   Takes the thinker header that precedes AScript and removes it from the thinker list with P_RemoveThinker,
    ///   which frees the zone block on a later tick.
    /// </summary>
    procedure ReleaseScript(AScript: PAcsScript);
    /// <summary>
    ///   Runs a line special for a script: casts ALine and AActivator to Pline_t and Pmobj_t and calls
    ///   P_ExecuteLineSpecial with ASpecial, the argument array and ASide. In the non-Hexen games it goes through the
    ///   UDMF special routines.
    /// </summary>
    procedure ExecuteLineSpecial(ASpecial: Integer; const AArguments: TAcsSpecialArguments;
      ALine, AActivator: Pointer; ASide: Integer);
    /// <summary>
    ///   Returns True when any sector with tag ATag has specialdata set, meaning a door, floor, platform or similar
    ///   thinker is already working on it. Scans all sectors with the tag.
    /// </summary>
    function IsTagBusy(ATag: Integer): Boolean;
    /// <summary>
    ///   Forwards to PO_Busy and tells whether polyobject number APolyobject is currently moving or rotating.
    /// </summary>
    function IsPolyobjectBusy(APolyobject: Integer): Boolean;
    /// <summary>
    ///   Looks up AFlatName with R_FlatNumForName and stores it in the floorpic (AFloor True) or ceilingpic of every
    ///   sector with tag ATag.
    /// </summary>
    procedure ChangeSectorFlat(ATag: Integer; const AFlatName: string; AFloor: Boolean);
    /// <summary>
    ///   Counts map objects. With ATid not 0 it walks the objects with that tid, filtering by the translated type
    ///   unless AThingType is 0; without ATid it walks the thinker list for mobjs of that type. Dead monsters
    ///   (MF_COUNTKILL with health 0 or less) are never counted, and unknown types give 0.
    /// </summary>
    function CountThings(AThingType, ATid: Integer): Integer;
    /// <summary>
    ///   Resolves ATextureName and writes it to the middle, bottom or top texture (by APosition) of side ASide of
    ///   every line with tag ALineTag.
    /// </summary>
    procedure SetLineTexture(ALineTag, ASide, APosition: Integer; const ATextureName: string);
    /// <summary>
    ///   Sets or clears the ML_BLOCKING flag in the flags of every line with tag ALineTag, according to ABlocking.
    /// </summary>
    procedure SetLineBlocking(ALineTag: Integer; ABlocking: Boolean);
    /// <summary>
    ///   Assigns ASpecial and the five arguments to every line with tag ALineTag. In the non-Hexen games the special
    ///   number is first remapped between the normal and the UDMF special ranges.
    /// </summary>
    procedure SetLineSpecial(ALineTag, ASpecial: Integer;
      const AArguments: TAcsLineSpecialArguments);
    /// <summary>
    ///   Sets the special of line ALine to 0 so it cannot be triggered again; does nothing when ALine is nil.
    /// </summary>
    procedure ClearLineSpecial(ALine: Pointer);
    /// <summary>
    ///   Plays the sound named ASoundName at AVolume from the sound origin of the front sector of ALine; with a nil
    ///   line the sound is played without origin.
    /// </summary>
    procedure PlaySectorSound(ALine: Pointer; const ASoundName: string; AVolume: Integer);
    /// <summary>
    ///   Plays ASoundName at AVolume from every map object with tid ATid, one sound per object found.
    /// </summary>
    procedure PlayThingSound(ATid: Integer; const ASoundName: string; AVolume: Integer);
    /// <summary>
    ///   Plays ASoundName at AVolume with no origin, so it is heard at the same level by everyone.
    /// </summary>
    procedure PlayAmbientSound(const ASoundName: string; AVolume: Integer);
    /// <summary>
    ///   Starts a sound sequence at the front sector sound origin of ALine (nil origin if no line). Hexen starts the
    ///   named sequence; the other games just play the sound with that name.
    /// </summary>
    procedure StartSoundSequence(ALine: Pointer; const ASequenceName: string);
    /// <summary>
    ///   Shows AText to the player that owns AActivator, or to the console player when the activator is nil or not a
    ///   player. Hexen uses P_SetMessage; the other games store the text in the player message field.
    /// </summary>
    procedure ShowMessage(AActivator: Pointer; const AText: string);
    /// <summary>
    ///   Sets the message of every player slot flagged as in game to AText (P_SetMessage in Hexen, the player message
    ///   field elsewhere).
    /// </summary>
    procedure ShowMessageToAll(const AText: string);
    /// <summary>
    ///   Sets the message of the console player only to AText (P_SetMessage in Hexen, the player message field
    ///   elsewhere).
    /// </summary>
    procedure ShowConsoleMessage(const AText: string);
  end;

implementation

uses
  System.SysUtils, // first: d_delphi must win for PByteArray
  d_delphi,
  d_think,
  d_player,
  doomdata,
  doomdef,
  g_game,
  info_h,
  p_acs,
  p_inter,
  DelphiDoom.Engine.World.InterRules,
  p_mobj,
  DelphiDoom.Engine.World.MobjRules,
  p_mobj_h,
  p_setup,
  p_spec_h,
  DelphiDoom.Engine.World.SpecRules,
  p_spec,
  p_tick,
{$IFDEF HEXEN}
  p_things,
{$ELSE}
  p_udmf,
  udmf_mobj,
  udmf_spec,
  udmf_things,
{$ENDIF}
  po_man,
  r_data,
  r_defs,
  s_sound,
  sounddata,
  sounds,
{$IFDEF HEXEN}
  s_sndseq,
{$ENDIF}
  DelphiDoom.Zone.Types;

const
  SRandomMissing = 'TEngineAcsHost: the random generator is nil';

{ TEngineAcsHost }

constructor TEngineAcsHost.Create(const ARandom: IGameRandom; const AZone: IZoneAllocator);
begin
  inherited Create;
  if not Assigned(ARandom) then
    raise EArgumentNilException.Create(SRandomMissing);
  if not Assigned(AZone) then
    raise EArgumentNilException.Create('AZone');
  FRandom := ARandom;
  FZone := AZone;
end;

function TEngineAcsHost.TicsPerSecond: Integer;
begin
  Result := TICRATE;
end;

function TEngineAcsHost.CurrentMap: Integer;
begin
  Result := TGameSession.GameMap;
end;

function TEngineAcsHost.LevelTime: Integer;
begin
  Result := TTickState.LevelTime;
end;

function TEngineAcsHost.GameType: TAcsGameType;
begin
  if not TGameSession.NetGame then
    Result := agtSinglePlayer
  else if TGameSession.DeathMatch <> 0 then
    Result := agtNetDeathmatch
  else
    Result := agtNetCooperative;
end;

function TEngineAcsHost.GameSkill: Integer;
begin
  Result := Ord(TGameSession.GameSkill);
end;

function TEngineAcsHost.PlayerCount: Integer;
var
  LIndex: Integer;
begin
  Result := 0;
  for LIndex := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[LIndex] then
      Inc(Result);
end;

function TEngineAcsHost.NextRandom: Integer;
begin
  Result := FRandom.NextPlay;
end;

function TEngineAcsHost.AllocateScript: PAcsScript;
var
  LScript: Pacs_t;
begin
  LScript := FZone.Allocate(SizeOf(acs_t), ZONE_TAG_LEVSPEC, nil);
  TDelphiRoutines.memset(LScript, 0, SizeOf(acs_t));
  LScript.thinker._function.acp1 := @TH_InterpretACS;
  TTickRoutines.P_AddThinker(@LScript.thinker);
  Result := PAcsScript(System.PByte(LScript) + SizeOf(thinker_t));
end;

procedure TEngineAcsHost.ReleaseScript(AScript: PAcsScript);
var
  LScript: Pacs_t;
begin
  LScript := Pacs_t(System.PByte(AScript) - SizeOf(thinker_t));
  TTickRoutines.P_RemoveThinker(@LScript.thinker);
end;

procedure TEngineAcsHost.ExecuteLineSpecial(ASpecial: Integer;
  const AArguments: TAcsSpecialArguments; ALine, AActivator: Pointer; ASide: Integer);
begin
{$IFNDEF HEXEN}TUdmfSpecRoutines.
{$ENDIF}P_ExecuteLineSpecial(ASpecial, PByteArray(@AArguments), Pline_t(ALine), ASide,
    Pmobj_t(AActivator));
end;

function TEngineAcsHost.IsTagBusy(ATag: Integer): Boolean;
var
  LSectorIndex: Integer;
begin
  LSectorIndex := -1;
  while
{$IFNDEF HEXEN}TUdmfSpecRoutines.
{$ENDIF}P_FindSectorFromTag2(ATag, LSectorIndex) >= 0 do
  begin
    if Assigned(TSetupBaseRoutines.sectors[LSectorIndex].specialdata) then
    begin
      Result := True;
      Exit;
    end;
  end;
  Result := False;
end;

function TEngineAcsHost.IsPolyobjectBusy(APolyobject: Integer): Boolean;
begin
  Result := TPolyobjRoutines.PO_Busy(APolyobject);
end;

procedure TEngineAcsHost.ChangeSectorFlat(ATag: Integer; const AFlatName: string;
  AFloor: Boolean);
var
  LFlat: Integer;
  LSectorIndex: Integer;
begin
  LFlat := TRendererData.R_FlatNumForName(AFlatName);
  LSectorIndex := -1;
  while
{$IFNDEF HEXEN}TUdmfSpecRoutines.
{$ENDIF}P_FindSectorFromTag2(ATag, LSectorIndex) >= 0 do
  begin
    if AFloor then
      TSetupBaseRoutines.sectors[LSectorIndex].floorpic := LFlat
    else
      TSetupBaseRoutines.sectors[LSectorIndex].ceilingpic := LFlat;
  end;
end;

function TEngineAcsHost.CountThings(AThingType, ATid: Integer): Integer;
var
  LThingType: mobjtype_t;
{$IFDEF HEXEN}
  LSearcher: Integer;
{$ELSE}
  LSearcher: Pointer;
{$ENDIF}
  LMobj: Pmobj_t;
  LThink: Pthinker_t;
begin
  Result := 0;
  if (AThingType <> 0) and
    ((AThingType < Low(TranslateThingType)) or (AThingType > High(TranslateThingType))) then
    Exit; // a type that does not exist: there are no such things
  if AThingType <> 0 then
    LThingType := TranslateThingType[AThingType]
  else
    LThingType := mobjtype_t(0);

  if ATid <> 0 then
  begin // count the things with the tid
{$IFDEF HEXEN}
    LSearcher := -1;
{$ELSE}
    LSearcher := @TTickState.ThinkerCap;
{$ENDIF}
    repeat
      LMobj :=
{$IFNDEF HEXEN}TUdmfMobjRoutines.
{$ENDIF}P_FindMobjFromTID(ATid,
{$IFDEF HEXEN}@LSearcher
{$ELSE}LSearcher
{$ENDIF});
      if not Assigned(LMobj) then
        Break;
      if AThingType = 0 then
        Inc(Result) // just count the tid
      else if Ord(LThingType) = LMobj._type then
      begin
        if (LMobj.flags and MF_COUNTKILL <> 0) and (LMobj.health <= 0) then
          Continue; // don't count dead monsters
        Inc(Result);
      end;
    until False;
  end
  else
  begin // count only the type
    LThink := TTickState.ThinkerCap.next;
    while LThink <> @TTickState.ThinkerCap do
    begin
      if @LThink._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
      begin
        LMobj := Pmobj_t(LThink);
        if (LMobj._type = Ord(LThingType)) and
          not ((LMobj.flags and MF_COUNTKILL <> 0) and (LMobj.health <= 0)) then
          Inc(Result);
      end;
      LThink := LThink.next;
    end;
  end;
end;

procedure TEngineAcsHost.SetLineTexture(ALineTag, ASide, APosition: Integer;
  const ATextureName: string);
var
  LTexture: Integer;
  LLine: Pline_t;
  LSearcher: Integer;
begin
  LTexture := TRendererData.R_TextureNumForName(ATextureName);
  LSearcher := -1;
  LLine :=
{$IFNDEF HEXEN}TUdmfSpecRoutines.
{$ENDIF}P_FindLine(ALineTag, @LSearcher);
  while Assigned(LLine) do
  begin
    if APosition = ACS_TEXTURE_MIDDLE then
      TSetupBaseRoutines.sides[LLine.sidenum[ASide]].midtexture := LTexture
    else if APosition = ACS_TEXTURE_BOTTOM then
      TSetupBaseRoutines.sides[LLine.sidenum[ASide]].bottomtexture := LTexture
    else // the top
      TSetupBaseRoutines.sides[LLine.sidenum[ASide]].toptexture := LTexture;
    LLine :=
{$IFNDEF HEXEN}TUdmfSpecRoutines.
{$ENDIF}P_FindLine(ALineTag, @LSearcher);
  end;
end;

procedure TEngineAcsHost.SetLineBlocking(ALineTag: Integer; ABlocking: Boolean);
var
  LLine: Pline_t;
  LSearcher: Integer;
  LBlocking: Integer;
begin
  if ABlocking then
    LBlocking := ML_BLOCKING
  else
    LBlocking := 0;
  LSearcher := -1;
  LLine :=
{$IFNDEF HEXEN}TUdmfSpecRoutines.
{$ENDIF}P_FindLine(ALineTag, @LSearcher);
  while Assigned(LLine) do
  begin
    LLine.flags := (LLine.flags and not ML_BLOCKING) or LBlocking;
    LLine :=
{$IFNDEF HEXEN}TUdmfSpecRoutines.
{$ENDIF}P_FindLine(ALineTag, @LSearcher);
  end;
end;

procedure TEngineAcsHost.SetLineSpecial(ALineTag, ASpecial: Integer;
  const AArguments: TAcsLineSpecialArguments);
var
  LLine: Pline_t;
  LSearcher: Integer;
begin
  LSearcher := -1;
  LLine :=
{$IFNDEF HEXEN}TUdmfSpecRoutines.
{$ENDIF}P_FindLine(ALineTag, @LSearcher);
  while Assigned(LLine) do
  begin
    LLine.special := ASpecial;
{$IFNDEF HEXEN}
    if TDelphiRoutines.IsIntegerInRange(LLine.special and 1023, 1, UDMF_NORMAL_ADD) then
      LLine.special := (LLine.special and 1023 + UDMF_SPECIAL_START) or (LLine.special and not 1023)
    else if TDelphiRoutines.IsIntegerInRange(LLine.special and 1023, UDMF_NORMAL_ADD, UDMF_SPECIAL_START + UDMF_NORMAL_ADD) then
      LLine.special := (LLine.special and 1023 - UDMF_NORMAL_ADD) or (LLine.special and not 1023);
{$ENDIF}
    LLine.arg1 := AArguments[0];
    LLine.arg2 := AArguments[1];
    LLine.arg3 := AArguments[2];
    LLine.arg4 := AArguments[3];
    LLine.arg5 := AArguments[4];
    LLine :=
{$IFNDEF HEXEN}TUdmfSpecRoutines.
{$ENDIF}P_FindLine(ALineTag, @LSearcher);
  end;
end;

procedure TEngineAcsHost.ClearLineSpecial(ALine: Pointer);
begin
  if Assigned(ALine) then
    Pline_t(ALine).special := 0;
end;

procedure TEngineAcsHost.PlaySectorSound(ALine: Pointer; const ASoundName: string;
  AVolume: Integer);
var
  LOrigin: Pmobj_t;
begin
  LOrigin := nil;
  if Assigned(ALine) then
    LOrigin := Pmobj_t(@Pline_t(ALine).frontsector.soundorg);
  TSoundRoutines.S_StartSoundAtVolume(LOrigin, TSoundsRoutines.S_GetSoundNumForName(ASoundName), AVolume);
end;

procedure TEngineAcsHost.PlayThingSound(ATid: Integer; const ASoundName: string;
  AVolume: Integer);
var
  LSound: Integer;
  LMobj: Pmobj_t;
{$IFDEF HEXEN}
  LSearcher: Integer;
{$ELSE}
  LSearcher: Pointer;
{$ENDIF}
begin
  LSound := TSoundsRoutines.S_GetSoundNumForName(ASoundName);
{$IFDEF HEXEN}
  LSearcher := -1;
{$ELSE}
  LSearcher := @TTickState.ThinkerCap;
{$ENDIF}
  LMobj :=
{$IFNDEF HEXEN}TUdmfMobjRoutines.
{$ENDIF}P_FindMobjFromTID(ATid,
{$IFDEF HEXEN}@LSearcher
{$ELSE}LSearcher
{$ENDIF});
  while Assigned(LMobj) do
  begin
    TSoundRoutines.S_StartSoundAtVolume(LMobj, LSound, AVolume);
    LMobj :=
{$IFNDEF HEXEN}TUdmfMobjRoutines.
{$ENDIF}P_FindMobjFromTID(ATid,
{$IFDEF HEXEN}@LSearcher
{$ELSE}LSearcher
{$ENDIF});
  end;
end;

procedure TEngineAcsHost.PlayAmbientSound(const ASoundName: string; AVolume: Integer);
begin
  TSoundRoutines.S_StartSoundAtVolume(nil, TSoundsRoutines.S_GetSoundNumForName(ASoundName), AVolume);
end;

procedure TEngineAcsHost.StartSoundSequence(ALine: Pointer; const ASequenceName: string);
var
  LOrigin: Pmobj_t;
begin
  LOrigin := nil;
  if Assigned(ALine) then
    LOrigin := Pmobj_t(@Pline_t(ALine).frontsector.soundorg);
{$IFDEF HEXEN}
  TSoundSequenceRoutines.S_StartSequenceName(LOrigin, ASequenceName);
{$ELSE}
  TSoundRoutines.S_StartSound(LOrigin, ASequenceName);
{$ENDIF}
end;

procedure TEngineAcsHost.ShowMessage(AActivator: Pointer; const AText: string);
var
  LPlayer: Pplayer_t;
begin
  if (Assigned(AActivator)) and (Assigned(Pmobj_t(AActivator).player)) then
    LPlayer := Pmobj_t(AActivator).player
  else
    LPlayer := @TGameSession.Players[TGameSession.ConsolePlayer];
{$IFDEF HEXEN}
  TInterRoutines.P_SetMessage(LPlayer, AText, True);
{$ELSE}
  LPlayer._message := ShortString(AText);
{$ENDIF}
end;

procedure TEngineAcsHost.ShowMessageToAll(const AText: string);
var
  LIndex: Integer;
begin
  for LIndex := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[LIndex] then
    begin
{$IFDEF HEXEN}
      TInterRoutines.P_SetMessage(@TGameSession.Players[LIndex], AText, True);
{$ELSE}
      TGameSession.Players[LIndex]._message := ShortString(AText);
{$ENDIF}
    end;
end;

procedure TEngineAcsHost.ShowConsoleMessage(const AText: string);
begin
{$IFDEF HEXEN}
  TInterRoutines.P_SetMessage(@TGameSession.Players[TGameSession.ConsolePlayer], AText, True);
{$ELSE}
  TGameSession.Players[TGameSession.ConsolePlayer]._message := ShortString(AText);
{$ENDIF}
end;

end.
