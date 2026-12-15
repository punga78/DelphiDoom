// TEMPORARY HARNESS (issue #271, never part of the engine projects): names that the waves of issue #266
// moved into classes. Included right after the `uses` of the implementation of a harness unit, so that
// it compiles both with the code that still has the global names (every `NOT DECLARED` test is false
// and nothing is declared) and with the code that has the classes. The harnesses only read the
// variables: a function is enough. Each shim needs the unit of its class in the `uses` of the harness,
// otherwise it is silently absent and the compiler reports the missing name.

{$IF NOT DECLARED(leveltime) AND DECLARED(TTickState)}
function leveltime: integer;
begin
  Result := TTickState.LevelTime;
end;
{$IFEND}

{$IF NOT DECLARED(P_Random) AND DECLARED(TEngineRandomRoutines)}
function P_Random: integer;
begin
  Result := TEngineRandomRoutines.P_Random;
end;
{$IFEND}

{$IF NOT DECLARED(P_RemoveThinker) AND DECLARED(TTickRoutines)}
procedure P_RemoveThinker(thinker: Pthinker_t);
begin
  TTickRoutines.P_RemoveThinker(thinker);
end;
{$IFEND}

{$IF NOT DECLARED(P_ThinkerIsRemoved) AND DECLARED(TTickRoutines)}
function P_ThinkerIsRemoved(thinker: Pthinker_t): boolean;
begin
  Result := TTickRoutines.P_ThinkerIsRemoved(thinker);
end;
{$IFEND}

{$IF NOT DECLARED(FixedMul) AND DECLARED(TEngineFixedRoutines)}
function FixedMul(const a, b: fixed_t): fixed_t;
begin
  Result := TEngineFixedRoutines.FixedMul(a, b);
end;
{$IFEND}

{$IF NOT DECLARED(P_FindLowestFloorSurrounding) AND DECLARED(TSpecBaseRoutines)}
function P_FindLowestFloorSurrounding(sec: Psector_t): fixed_t;
begin
  Result := TSpecBaseRoutines.P_FindLowestFloorSurrounding(sec);
end;

function P_FindHighestFloorSurrounding(sec: Psector_t): fixed_t;
begin
  Result := TSpecBaseRoutines.P_FindHighestFloorSurrounding(sec);
end;

function P_FindNextHighestFloor(sec: Psector_t; currentheight: integer): fixed_t;
begin
  Result := TSpecBaseRoutines.P_FindNextHighestFloor(sec, currentheight);
end;
{$IFEND}

{$IF NOT DECLARED(UdmfPlatLoadState) AND DECLARED(TPlatThinkerRoutines)}
function UdmfPlatKindOf(AType: plattype_e): TUdmfPlatKind;
begin
  Result := TPlatThinkerRoutines.UdmfPlatKindOf(AType);
end;

procedure UdmfPlatLoadState(APlat: Pplat_t; out AState: TPlatState);
begin
  TPlatThinkerRoutines.UdmfPlatLoadState(APlat, AState);
end;

procedure UdmfPlatStoreState(APlat: Pplat_t; const AState: TPlatState);
begin
  TPlatThinkerRoutines.UdmfPlatStoreState(APlat, AState);
end;
{$IFNDEF HEXEN}

function PlatKindOf(AType: plattype_e): TPlatKind;
begin
  Result := TPlatThinkerRoutines.PlatKindOf(AType);
end;

procedure PlatLoadState(APlat: Pplat_t; out AState: TPlatState);
begin
  TPlatThinkerRoutines.PlatLoadState(APlat, AState);
end;

procedure PlatStoreState(APlat: Pplat_t; const AState: TPlatState);
begin
  TPlatThinkerRoutines.PlatStoreState(APlat, AState);
end;
{$ENDIF}
{$IFEND}

{$IF NOT DECLARED(DoorKindToNeutral) AND DECLARED(TEngineDoorKinds)}
function DoorKindToNeutral(AKind: vldoor_e): TDoorKind;
begin
  Result := TEngineDoorKinds.DoorKindToNeutral(AKind);
end;
{$IFEND}

{$IF NOT DECLARED(compatibilitymode) AND DECLARED(TGameSession)}
function compatibilitymode: boolean;
begin
  Result := TGameSession.CompatibilityMode;
end;
{$IFEND}

{$IF NOT DECLARED(numlines) AND DECLARED(TSetupBaseRoutines)}
function numvertexes: integer;
begin
  Result := TSetupBaseRoutines.numvertexes;
end;

function vertexes: Pvertex_tArray;
begin
  Result := TSetupBaseRoutines.vertexes;
end;

function numsegs: integer;
begin
  Result := TSetupBaseRoutines.numsegs;
end;

function segs: Pseg_tArray;
begin
  Result := TSetupBaseRoutines.segs;
end;

function numsectors: integer;
begin
  Result := TSetupBaseRoutines.numsectors;
end;

function sectors: Psector_tArray;
begin
  Result := TSetupBaseRoutines.sectors;
end;

function numsubsectors: integer;
begin
  Result := TSetupBaseRoutines.numsubsectors;
end;

function subsectors: Psubsector_tArray;
begin
  Result := TSetupBaseRoutines.subsectors;
end;

function numnodes: integer;
begin
  Result := TSetupBaseRoutines.numnodes;
end;

function nodes: Pnode_tArray;
begin
  Result := TSetupBaseRoutines.nodes;
end;

function numlines: integer;
begin
  Result := TSetupBaseRoutines.numlines;
end;

function lines: Pline_tArray;
begin
  Result := TSetupBaseRoutines.lines;
end;

function numsides: integer;
begin
  Result := TSetupBaseRoutines.numsides;
end;

function sides: Pside_tArray;
begin
  Result := TSetupBaseRoutines.sides;
end;
{$IFEND}

// blockmap and reject of the level: class vars of TSetupBaseRoutines (waves 8-11)
{$IF NOT DECLARED(bmapwidth) AND DECLARED(TSetupBaseRoutines)}
function rejectmatrixsize: integer;
begin
  Result := TSetupBaseRoutines.rejectmatrixsize;
end;

function rejectmatrix: d_delphi.PByteArray;
begin
  Result := TSetupBaseRoutines.rejectmatrix;
end;

function bmapwidth: integer;
begin
  Result := TSetupBaseRoutines.bmapwidth;
end;

function bmapheight: integer;
begin
  Result := TSetupBaseRoutines.bmapheight;
end;

function bmaporgx: fixed_t;
begin
  Result := TSetupBaseRoutines.bmaporgx;
end;

function bmaporgy: fixed_t;
begin
  Result := TSetupBaseRoutines.bmaporgy;
end;

function internalblockmapformat: boolean;
begin
  Result := TSetupBaseRoutines.internalblockmapformat;
end;

function blockmaplump: d_delphi.PIntegerArray;
begin
  Result := TSetupBaseRoutines.blockmaplump;
end;

function blockmap: d_delphi.PIntegerArray;
begin
  Result := TSetupBaseRoutines.blockmap;
end;
{$IFEND}

{$IF NOT DECLARED(myargc) AND DECLARED(TArgvRoutines)}
function myargc: integer;
begin
  Result := TArgvRoutines.myargc;
end;
{$IFEND}

{$IFDEF HEXEN}
{$IF NOT DECLARED(P_ActivateLine) AND DECLARED(TSpecRoutines)}
function P_ActivateLine(line: Pline_t; mo: Pmobj_t; side: integer; activationType: integer): boolean;
begin
  Result := TSpecRoutines.P_ActivateLine(line, mo, side, activationType);
end;
{$IFEND}
{$ELSE}
{$IF NOT DECLARED(P_UseSpecialLine) AND DECLARED(TSwitchRoutines)}
function P_UseSpecialLine(thing: Pmobj_t; line: Pline_t; side: integer): boolean;
begin
  Result := TSwitchRoutines.P_UseSpecialLine(thing, line, side);
end;
{$IFEND}

{$IF NOT DECLARED(P_CrossSpecialLine) AND DECLARED(TSpecRoutines)}
procedure P_CrossSpecialLine(linenum: integer; side: integer; thing: Pmobj_t);
begin
  TSpecRoutines.P_CrossSpecialLine(linenum, side, thing);
end;
{$IFEND}
{$ENDIF}

{$IF NOT DECLARED(consoleplayer) AND DECLARED(TGameSession)}
function consoleplayer: integer;
begin
  Result := TGameSession.ConsolePlayer;
end;

function gametic: integer;
begin
  Result := TGameSession.GameTic;
end;
{$IFEND}

{$IF NOT DECLARED(char8tostring) AND DECLARED(TWadRoutines)}
function char8tostring(src: char8_t): string;
begin
  Result := TWadRoutines.char8tostring(src);
end;

function W_GetNameForNum(const lump: integer): char8_t;
begin
  Result := TWadRoutines.W_GetNameForNum(lump);
end;
{$IFEND}

{$IF NOT DECLARED(W_NumLumps) AND DECLARED(TWadRoutines)}
function W_NumLumps: integer;
begin
  Result := TWadRoutines.W_NumLumps;
end;

function W_LumpLength(const lump: integer): integer;
begin
  Result := TWadRoutines.W_LumpLength(lump);
end;

function W_CheckNumForName(const name: string; const flags: LongWord = $0): integer;
begin
  Result := TWadRoutines.W_CheckNumForName(name, flags);
end;
{$IFEND}

{$IF NOT DECLARED(R_GetLumpForFlat) AND DECLARED(TRendererData)}
function R_GetLumpForFlat(const AFlat: integer): integer;
begin
  Result := TRendererData.R_GetLumpForFlat(AFlat);
end;
{$IFEND}

// Issue #273: the delegate M_CheckParm of m_argv is gone (callers use TArgvRoutines)
{$IF NOT DECLARED(M_CheckParm) AND DECLARED(TArgvRoutines)}
function M_CheckParm(const ACheck: string): integer;
begin
  Result := TArgvRoutines.M_CheckParm(ACheck);
end;
{$IFEND}

{$IFDEF HARNESS_COMPAT_GAME}
function HarnessPlayer(AIndex: integer): Pplayer_t;
begin
{$IF DECLARED(TGameSession)}
  Result := @TGameSession.Players[AIndex];
{$ELSE}
  Result := @players[AIndex];
{$IFEND}
end;

{$IFDEF HARNESS_COMPAT_THINKERS}
// The head of the list of the thinkers and the test "is this thinker a mobj"
function HarnessThinkerCap: Pthinker_t;
begin
{$IF DECLARED(TTickState)}
  Result := @TTickState.ThinkerCap;
{$ELSE}
  Result := @thinkercap;
{$IFEND}
end;

function HarnessIsMobjThinker(AThinker: Pthinker_t): boolean;
begin
{$IF DECLARED(TMobjBaseRoutines)}
  Result := @AThinker._function.acp1 = @TMobjBaseRoutines.P_MobjThinker;
{$ELSE}
  Result := @AThinker._function.acp1 = @P_MobjThinker;
{$IFEND}
end;
{$ENDIF}

// Variables of g_game that the harnesses write too (class vars of TGameSession since issue #245): accessors
// with a name of their own, defined for the old code and for the new one. Need g_game in the `uses`.
function HarnessPlayerMo(AIndex: integer): Pmobj_t;
begin
{$IF DECLARED(TGameSession)}
  Result := TGameSession.Players[AIndex].mo;
{$ELSE}
  Result := players[AIndex].mo;
{$IFEND}
end;

function HarnessGetGameAction: gameaction_t;
begin
{$IF DECLARED(TGameSession)}
  Result := TGameSession.GameAction;
{$ELSE}
  Result := gameaction;
{$IFEND}
end;

procedure HarnessSetGameAction(AValue: gameaction_t);
begin
{$IF DECLARED(TGameSession)}
  TGameSession.GameAction := AValue;
{$ELSE}
  gameaction := AValue;
{$IFEND}
end;
{$ENDIF}
