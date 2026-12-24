{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the info tables - the old code of info_common,         }
{  info_fnd, info_rnd and of the state names of sc_states                      }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// The routines of IdTech1\Base\info_common.pas, info_fnd.pas, info_rnd.pas and of the names of the states
// of sc_states.pas as they were before issue #185 (commit 63a151cc), cut out by the script that
// made this file and renamed with the prefix Legacy_ (the Doom branch of info_rnd). The tables of
// the game (mobjinfo, states, sprnames) are the variables below, filled by the test; the
// functions of the engine around the code (warnings, errors, N_Random, SC_AddConst, SC_EvalString)
// are replaced by stubs that write a log.
{$DEFINE DOOM}
unit DelphiDoom.Tests.InfoTables.LegacyInfo;

interface

uses
  System.SysUtils,
  System.Classes,
  d_delphi,
  DelphiDoom.Tests.InfoTables.LegacyTokens,
  DelphiDoom.Tests.InfoTables.LegacyParams;

const
  MOBJINFONAMESIZE = 30;
  // the things that are "built in": the first ones of the table
  DO_NUMMOBJTYPES = 10;
  S_NULL = 0;
  FF_FRAMEMASK = $7fff;
  MAXPLAYERS = 4;
  MF_SHOOTABLE = 4;
  MF_COUNTKILL = 4194304;
  MININT = Low(Integer);
  IG_INVALID = MININT;
  IG_DEFAULT = 0;
  IG_END = 1;
  PG_INVALID = MININT;
  PG_GROUPLESS = -1;
  PG_DEFAULT = 0;
  PG_BARON = 1;
  PG_END = 2;
  SG_INVALID = MININT;
  SG_DEFAULT = 0;
  SG_END = 1;
  MAXTABLE = 256;

type
  Pmobjinfo_t = ^mobjinfo_t;
  mobjinfo_t = record
    name: array[0..MOBJINFONAMESIZE - 1] of AnsiChar;
    inheritsfrom: integer;
    doomednum: integer;
    spawnstate: integer;
    spawnhealth: integer;
    seestate: integer;
    painstate: integer;
    meleestate: integer;
    missilestate: integer;
    deathstate: integer;
    xdeathstate: integer;
    raisestate: integer;
    healstate: integer;
    crashstate: integer;
    crushstate: integer;
    interactstate: integer;
    flags: integer;
  end;
  mobjinfo_tArray = array[0..MAXTABLE - 1] of mobjinfo_t;
  Pmobjinfo_tArray = ^mobjinfo_tArray;

  Pstate_t = ^state_t;
  state_t = record
    sprite: integer;
    frame: integer;
    tics: integer;
    nextstate: integer;
    owners: TDNumberList;
  end;
  state_tArray = array[0..MAXTABLE - 1] of state_t;
  Pstate_tArray = ^state_tArray;

  Pmobj_t = ^mobj_t;
  mobj_t = record
    info: Pmobjinfo_t;
    state: Pstate_t;
  end;

var
  mobjinfo: Pmobjinfo_tArray;
  states: Pstate_tArray;
  nummobjtypes: integer;
  numstates: integer;
  numsprites: integer;
  sprnames: PIntegerArray;
  legacy_statenames: TLegacyTokenList;
  infighting_groups: TDTextList;
  projectile_groups: TDTextList;
  splash_groups: TDTextList;
  // what the stubs write: warnings, errors and the constants added by the group names
  LegacyLog: TStringList;
  Legacy_NRandomFunc: TFunc<Integer>;
  Legacy_ValidFunc: TFunc<Integer, Boolean>;
  Legacy_SeedValue: Integer;

function Legacy_NRandom: integer;
function Legacy_ValidThing(const ADoomnum: integer): boolean;
function Legacy_SystemRandomSeed: integer;
procedure Legacy_Warning(const AFmt: string); overload;
procedure Legacy_Warning(const AFmt: string; const AArgs: array of const); overload;
procedure Legacy_Error(const AFmt: string); overload;
procedure Legacy_Error(const AFmt: string; const AArgs: array of const); overload;
function Legacy_SC_AddConst(const AName: string; const AValue: integer): boolean;
function Legacy_IsMonsterOf(AType: integer): boolean;

procedure Legacy_Info_InitDnLookUp;
procedure Legacy_Info_ShutDownDnLookUp;
function Legacy_Info_AddMobjNameAlias(const AAlias1: string; const AAlias2: string): boolean;
function Legacy_Info_GetMobjNumForDoomNum(const ADn: integer): integer;
procedure Legacy_Info_CheckStates;
function Legacy_Info_GetSpriteNumForName(const AName: string): integer;
function Legacy_Info_GetSpriteNameForNum(const AId: integer): string;
function Legacy_Info_CheckSpriteNumForName(const AName: string): integer;
function Legacy_Info_GetMobjNumForName(const AName: string): integer;
function Legacy_Info_GetMobjName(const AMobj_no: integer): string;
function Legacy_Info_GetInheritance(const AImo: Pmobjinfo_t): integer;
function Legacy_Info_GetStatesForMobjInfo(const AMobjno: integer): TDNumberList;
function Legacy_Info_InfightingGroupToString(const AI: integer): string;
function Legacy_Info_InfightingGroupToInt(const AText: string): integer;
function Legacy_Info_ProjectileGroupToString(const AI: integer): string;
function Legacy_Info_ProjectileGroupToInt(const AText: string): integer;
function Legacy_Info_SplashGroupToString(const AI: integer): string;
function Legacy_Info_SplashGroupToInt(const AText: string): integer;
function Legacy_Info_FindStatesFromSprite(const ASp: string): TDNumberList;
procedure Legacy_Info_InitRandomMonsters;
procedure Legacy_Info_ShutDownRandomMonsters;
function Legacy_Info_SelectRandomMonster(AType: integer): integer;
function Legacy_Info_IsMonster(AType: integer): boolean;
function Legacy_P_GetStateFromName(const AActor: Pmobj_t; const AS1: string): integer;
function Legacy_P_GetStateFromNameWithOffsetCheck(const AActor: Pmobj_t; const AS1: string): integer;

implementation

const
  SReportedError = 'error %s';

type
  randompool_t = record
    check: integer;
    list: TDNumberList;
  end;

const
  DNLOOKUPSIZE = $10000;
  NUMMONSTERSCATEGORIES = 5;

var
  dnLookUp: PIntegerArray = nil;
  mobjinfo_aliases: TDStringList = nil;
  rnd_monsters: array[0..NUMMONSTERSCATEGORIES - 1] of randompool_t;
  rnd_monstersinitialized: boolean = false;

function Legacy_NRandom: integer;
begin
  result := Legacy_NRandomFunc();
end;

function Legacy_ValidThing(const ADoomnum: integer): boolean;
begin
  result := Legacy_ValidFunc(ADoomnum);
end;

function Legacy_SystemRandomSeed: integer;
begin
  result := Legacy_SeedValue;
end;

procedure Legacy_Warning(const AFmt: string);
begin
  LegacyLog.Add('warning ' + AFmt);
end;

procedure Legacy_Warning(const AFmt: string; const AArgs: array of const);
begin
  LegacyLog.Add('warning ' + Format(AFmt, AArgs));
end;

procedure Legacy_Error(const AFmt: string);
begin
  raise Exception.CreateFmt(SReportedError, [AFmt]);
end;

procedure Legacy_Error(const AFmt: string; const AArgs: array of const);
begin
  raise Exception.CreateFmt(SReportedError, [Format(AFmt, AArgs)]);
end;

function Legacy_SC_AddConst(const AName: string; const AValue: integer): boolean;
begin
  LegacyLog.Add('const ' + AName + ' ' + IntToStr(AValue));
  result := true;
end;

function Legacy_IsMonsterOf(AType: integer): boolean;
begin
  result := Legacy_Info_IsMonster(AType);
end;

procedure Legacy_Info_InitDnLookUp;
begin
  if not Assigned(dnLookUp) then
    dnLookUp := TDelphiRoutines.mallocz(DNLOOKUPSIZE * SizeOf(integer));

  if not Assigned(mobjinfo_aliases) then
    mobjinfo_aliases := TDStringList.Create;
end;


procedure Legacy_Info_ShutDownDnLookUp;
begin
  TDelphiRoutines.memfree(pointer(dnLookUp), DNLOOKUPSIZE * SizeOf(integer));
  mobjinfo_aliases.Free;
  mobjinfo_aliases := nil;
end;


function Legacy_Info_GetMobjNumForAlias(const AName: string): integer;
const
  DEH_ACTOR_PREFIX = 'DEH_ACTOR_';
var
  LI: integer;
  LCheck: string;
  LSnum: string;
begin
  if not Assigned(mobjinfo_aliases) then
  begin
    result := -1;
    exit;
  end;

  LCheck := TDelphiRoutines.strupper(TDelphiRoutines.strremovespaces(AName));
  if TDelphiRoutines.Pos1(DEH_ACTOR_PREFIX, LCheck) then
  begin
    LSnum := Copy(LCheck, Length(DEH_ACTOR_PREFIX) + 1, Length(LCheck) - Length(DEH_ACTOR_PREFIX));
    if TDelphiRoutines.StrIsLongWord(LSnum) then
    begin
      result := TDelphiRoutines.atoi(LSnum);
      if TDelphiRoutines.IsIntegerInRange(result, 0, nummobjtypes - 1) then
        exit;
    end;
  end;

  LCheck := LCheck + '=';
  for LI := mobjinfo_aliases.Count - 1 downto 0 do
  begin
    if TDelphiRoutines.Pos1(LCheck, mobjinfo_aliases.Strings[LI]) then
    begin
      TDelphiRoutines.splitstring_ch(mobjinfo_aliases.Strings[LI], LCheck, LSnum, '=');
      result := TDelphiRoutines.atoi(LSnum);
      exit;
    end;
  end;

  result := -1;
end;


function Legacy_Info_AddMobjNameAlias(const AAlias1: string; const AAlias2: string): boolean;
var
  LNum1, LNum2: integer;
  LStr: string;
begin
  if not Assigned(mobjinfo_aliases) then
  begin
    result := false;
    exit;
  end;
  LNum1 := Legacy_Info_GetMobjNumForName(AAlias1);
  if LNum1 >= 0 then
  begin
    LStr := TDelphiRoutines.strupper(TDelphiRoutines.strremovespaces(AAlias2)) + '=' + TDelphiRoutines.itoa(LNum1);
    if mobjinfo_aliases.IndexOf(LStr) < 0 then
      mobjinfo_aliases.Add(LStr);
  end;
  LNum2 := Legacy_Info_GetMobjNumForName(AAlias2);
  if LNum2 >= 0 then
  begin
    LStr := TDelphiRoutines.strupper(TDelphiRoutines.strremovespaces(AAlias1)) + '=' + TDelphiRoutines.itoa(LNum2);
    if mobjinfo_aliases.IndexOf(LStr) < 0 then
      mobjinfo_aliases.Add(LStr);
  end;
  result := (LNum1 >= 0) or (LNum2 >= 0);
end;


function Legacy_Info_GetMobjNumForDoomNum(const ADn: integer): integer;
var
  LI: integer;
  LIdx: integer;
begin
  if Assigned(dnLookUp) then
  begin
    LIdx := ADn mod DNLOOKUPSIZE;
    if (LIdx >= 0) and (LIdx < DNLOOKUPSIZE) then
    begin
      LIdx := dnLookUp[LIdx];
      if (LIdx >= 0) and (LIdx < nummobjtypes) then
        if mobjinfo[LIdx].doomednum = ADn then
        begin
          result := LIdx;
          Exit;
        end;
    end;
  end;

  // JVAL 20201215
  // Changed traverse order of mobjinfo table.
  // For custom content [Ord(DO_NUMMOBJTYPES)..nummobjtypes - 1] the search is
  // done backwards.
  // For build-in content [0..Ord(DO_NUMMOBJTYPES) - 1] the search is done
  // forward

  // First Backward search for custom content
  for LI := nummobjtypes - 1 downto Ord(DO_NUMMOBJTYPES) do
  begin
    if mobjinfo[LI].doomednum = ADn then
    begin
      result := LI;
      if Assigned(dnLookUp) then
        dnLookUp[ADn mod DNLOOKUPSIZE] := LI;
      Exit;
    end;
  end;

  // Forward search for build-in content
  for LI := 1 to Ord(DO_NUMMOBJTYPES) - 1 do
  begin
    if mobjinfo[LI].doomednum = ADn then
    begin
      result := LI;
      if Assigned(dnLookUp) then
        dnLookUp[ADn mod DNLOOKUPSIZE] := LI;
      Exit;
    end;
  end;
  result := -1;
end;


procedure Legacy_Info_CheckStates;
var
  LI: integer;
  LLoops: integer;
  LSt: Pstate_t;
begin
  for LI := 0 to numstates - 1 do
  begin
    LLoops := 0;
    LSt := @states[LI];
    repeat
      if LSt.nextstate = S_NULL then
        break;
      LSt := @states[Ord(LSt.nextstate)];
      inc(LLoops);
      if LLoops > $FFFF then
      begin
        Legacy_Warning('Legacy_Info_CheckStates(): State %d has possible infinite loop.'#13#10, [LI]);
        break;
      end;
    until LSt.tics <> 0;
  end;
end;


function Legacy_Info_GetSpriteNumForName(const AName: string): integer;
var
  LSpr_name: string;
  LI: integer;
  LCheck: integer;
begin
  result := TDelphiRoutines.atoi(AName, -1);

  if (result >= 0) and (result < numsprites) and (TDelphiRoutines.itoa(result) = AName) then
    exit;

  if Length(AName) <> 4 then
    Legacy_Error('Legacy_Info_GetSpriteNumForName(): Sprite name "%s" must have 4 characters', [AName]);

  LSpr_name := TDelphiRoutines.strupper(AName);

  LCheck := Ord(LSpr_name[1]) +
           Ord(LSpr_name[2]) shl 8 +
           Ord(LSpr_name[3]) shl 16 +
           Ord(LSpr_name[4]) shl 24;

  for LI := 0 to numsprites - 1 do
    if sprnames[LI] = LCheck then
    begin
      result := LI;
      exit;
    end;

  result := numsprites;

  sprnames[numsprites] := LCheck;
  inc(numsprites);
  TDelphiRoutines.realloc(pointer(sprnames), numsprites * 4, (numsprites + 1) * 4);
  sprnames[numsprites] := 0;
end;


function Legacy_Info_GetSpriteNameForNum(const AId: integer): string;
var
  LCheck: LongWord;
begin
  result := '';
  if (AId < 0) or (AId >= numsprites) then
    exit;

  LCheck := PLongWord(@sprnames[AId])^;
  result := Chr(LCheck and $FF) + Chr((LCheck shr 8) and $FF) + Chr((LCheck shr 16) and $FF) + Chr((LCheck shr 24) and $FF);
end;


function Legacy_Info_CheckSpriteNumForName(const AName: string): integer;
var
  LSpr_name: string;
  LI: integer;
  LCheck: integer;
begin
  result := TDelphiRoutines.atoi(AName, -1);

  if (result >= 0) and (result < numsprites) and (TDelphiRoutines.itoa(result) = AName) then
    exit;

  if Length(AName) <> 4 then
    Legacy_Error('Legacy_Info_CheckSpriteNumForName(): Sprite name "%s" must have 4 characters', [AName]);

  LSpr_name := TDelphiRoutines.strupper(AName);

  LCheck := Ord(LSpr_name[1]) +
           Ord(LSpr_name[2]) shl 8 +
           Ord(LSpr_name[3]) shl 16 +
           Ord(LSpr_name[4]) shl 24;

  for LI := 0 to numsprites - 1 do
    if sprnames[LI] = LCheck then
    begin
      result := LI;
      exit;
    end;

  result := -1;
end;


function Legacy_Info_GetMobjNumForName(const AName: string): integer;
var
  LMobj_name: string;
  LCheck: string;
  LI: integer;
begin
  if (AName = '') or (AName = '-1') then
  begin
    result := -1;
    exit;
  end;

  result := TDelphiRoutines.atoi(AName, -1);

  if (result >= 0) and (result < nummobjtypes) and (TDelphiRoutines.itoa(result) = AName) then
    exit;

  LMobj_name := TDelphiRoutines.strupper(TDelphiRoutines.strtrim(AName));
  if Length(LMobj_name) > MOBJINFONAMESIZE then
    SetLength(LMobj_name, MOBJINFONAMESIZE);
  for LI := nummobjtypes - 1 downto 0 do
  begin
    LCheck := Legacy_Info_GetMobjName(LI);
    TDelphiRoutines.trimprocU(LCheck);
    if LCheck = LMobj_name then
    begin
      result := LI;
      exit;
    end;
  end;

  LMobj_name := TDelphiRoutines.strremovespaces(TDelphiRoutines.strupper(TDelphiRoutines.strtrim(AName)));
  if Length(LMobj_name) > MOBJINFONAMESIZE then
    SetLength(LMobj_name, MOBJINFONAMESIZE);
  for LI := nummobjtypes - 1 downto 0 do
  begin
    LCheck := Legacy_Info_GetMobjName(LI);
    LCheck := TDelphiRoutines.strremovespaces(TDelphiRoutines.strupper(TDelphiRoutines.strtrim(LCheck)));
    if LCheck = LMobj_name then
    begin
      result := LI;
      exit;
    end;
  end;

  result := Legacy_Info_GetMobjNumForAlias(LMobj_name);
end;


function Legacy_Info_GetMobjName(const AMobj_no: integer): string;
var
  LI: integer;
  LP: PAnsiChar;
begin
  result := '';
  LP := @mobjinfo[AMobj_no].name[0];
  for LI := 0 to MOBJINFONAMESIZE - 1 do
    if LP^ = #0 then
      exit
    else
    begin
      result := result + LP^;
      inc(LP);
    end;
end;


function Legacy_Info_GetInheritance(const AImo: Pmobjinfo_t): integer;
var
  LMo: Pmobjinfo_t;
  LLoops: integer;
begin
  LMo := AImo;
  result := LMo.inheritsfrom;

  if result <> -1 then
  begin
    LLoops := 0;
    while true do
    begin
      LMo := @mobjinfo[LMo.inheritsfrom];
      if LMo.inheritsfrom = -1 then
        exit
      else
        result := LMo.inheritsfrom;
      // JVAL: Prevent wrong inheritances of actordef lumps
      inc(LLoops);
      if LLoops > nummobjtypes then
      begin
        result := -1;
        break;
      end;
    end;
  end;

  if result = -1 then
    result :=  (integer(AImo) - integer(@mobjinfo[0])) div SizeOf(mobjinfo_t);

end;


function Legacy_Info_GetStatesForMobjInfo(const AMobjno: integer): TDNumberList;
var
  LN: TDNumberList;
  LSt: integer;

  procedure _AddStates(AStnum: integer);
  var
    LI: integer;
  begin
    for LI := 0 to numstates - 1 do
    begin
      if LN.IndexOf(AStnum) >= 0 then
        exit
      else
      begin
        if AStnum <= 0 then
          exit;
        LN.Add(AStnum);
        AStnum := Ord(states[AStnum].nextstate);
        if AStnum <= 0 then
          exit;
      end;
    end;
  end;

begin
  LN := TDNumberList.Create;
  if AMobjno < 0 then
  begin
    result := LN;
    exit;
  end;

  _AddStates(mobjinfo[AMobjno].spawnstate);
  _AddStates(mobjinfo[AMobjno].seestate);
  _AddStates(mobjinfo[AMobjno].painstate);
  _AddStates(mobjinfo[AMobjno].meleestate);
  _AddStates(mobjinfo[AMobjno].missilestate);
  _AddStates(mobjinfo[AMobjno].deathstate);
  _AddStates(mobjinfo[AMobjno].xdeathstate);
  _AddStates(mobjinfo[AMobjno].raisestate);
  _AddStates(mobjinfo[AMobjno].healstate);
  _AddStates(mobjinfo[AMobjno].crashstate);
  _AddStates(mobjinfo[AMobjno].crushstate);
  _AddStates(mobjinfo[AMobjno].interactstate);

  for LSt := 0 to numstates - 1 do
    if Assigned(states[LSt].owners) then
      if LN.IndexOf(LSt) < 0 then
        if states[LSt].owners.IndexOf(AMobjno) >= 0 then
          LN.Add(LSt);

  result := LN;
end;


function Legacy_Info_InfightingGroupToString(const AI: integer): string;
begin
  if AI = IG_DEFAULT then
    result := 'IG_DEFAULT'
  else if AI = IG_INVALID then
    result := 'IG_INVALID'
  else if TDelphiRoutines.IsIntegerInRange(AI, 0, infighting_groups.Count - 1) then
    result := infighting_groups.Strings[AI]
  else
    result := TDelphiRoutines.itoa(AI);
end;


function Legacy_Info_InfightingGroupToInt(const AText: string): integer;
var
  LCheck: string;
begin
  LCheck := TDelphiRoutines.strupper(AText);
  if not TDelphiRoutines.Pos1('IG_', LCheck) then
    LCheck := 'IG_' + LCheck;

  if LCheck = 'IG_DEFAULT' then
  begin
    result := IG_DEFAULT;
    exit;
  end;

  if LCheck = 'IG_INVALID' then
  begin
    result := IG_INVALID;
    exit;
  end;

  result := infighting_groups.IndexOf(LCheck);
  if result >= 0 then
    exit;

  result := TDelphiRoutines.atoi(AText);
  if result < 0 then
    result := IG_INVALID
  else
  begin
    LCheck := 'IG_' + TDelphiRoutines.itoa(result);
    result := infighting_groups.Add(LCheck);
    Legacy_SC_AddConst(LCheck, result); // JVAL: 20220104 - Dynamically add const
  end;
end;


function Legacy_Info_ProjectileGroupToString(const AI: integer): string;
begin
  if AI = PG_GROUPLESS then
    result := 'PG_GROUPLESS'
  else if AI = PG_INVALID then
    result := 'PG_INVALID'
  else if AI = PG_DEFAULT then
    result := 'PG_DEFAULT'
{$IFDEF DOOM}
  else if AI = PG_BARON then
    result := 'PG_BARON'
{$ENDIF}
  else if TDelphiRoutines.IsIntegerInRange(AI, 0, projectile_groups.Count - 1) then
    result := projectile_groups.Strings[AI]
  else
    result := TDelphiRoutines.itoa(AI);
end;


function Legacy_Info_ProjectileGroupToInt(const AText: string): integer;
var
  LCheck: string;
begin
  LCheck := TDelphiRoutines.strupper(AText);
  if not TDelphiRoutines.Pos1('PG_', LCheck) then
    LCheck := 'PG_' + LCheck;

  if LCheck = 'PG_GROUPLESS' then
  begin
    result := PG_GROUPLESS;
    exit;
  end;

  if LCheck = 'PG_INVALID' then
  begin
    result := PG_INVALID;
    exit;
  end;

  if LCheck = 'PG_DEFAULT' then
  begin
    result := PG_DEFAULT;
    exit;
  end;

{$IFDEF DOOM}
  if LCheck = 'PG_BARON' then
  begin
    result := PG_BARON;
    exit;
  end;
{$ENDIF}

  result := projectile_groups.IndexOf(LCheck);
  if result >= 0 then
    exit;

  result := TDelphiRoutines.atoi(AText);
  if result < 0 then
    result := PG_GROUPLESS
  else
  begin
    LCheck := 'PG_' + TDelphiRoutines.itoa(result);
    result := projectile_groups.Add(LCheck);
    Legacy_SC_AddConst(LCheck, result); // JVAL: 20220104 - Dynamically add const
  end;
end;


function Legacy_Info_SplashGroupToString(const AI: integer): string;
begin
  if AI = SG_DEFAULT then
    result := 'SG_DEFAULT'
  else if AI = SG_INVALID then
    result := 'SG_INVALID'
  else if TDelphiRoutines.IsIntegerInRange(AI, 0, splash_groups.Count - 1) then
    result := splash_groups.Strings[AI]
  else
    result := TDelphiRoutines.itoa(AI);
end;


function Legacy_Info_SplashGroupToInt(const AText: string): integer;
var
  LCheck: string;
begin
  LCheck := TDelphiRoutines.strupper(AText);
  if not TDelphiRoutines.Pos1('SG_', LCheck) then
    LCheck := 'SG_' + LCheck;

  if LCheck = 'SG_DEFAULT' then
  begin
    result := SG_DEFAULT;
    exit;
  end;

  if LCheck = 'SG_INVALID' then
  begin
    result := SG_INVALID;
    exit;
  end;

  result := splash_groups.IndexOf(LCheck);
  if result >= 0 then
    exit;

  result := TDelphiRoutines.atoi(AText);
  if result < 0 then
    result := SG_INVALID
  else
  begin
    LCheck := 'SG_' + TDelphiRoutines.itoa(result);
    result := splash_groups.Add(LCheck);
    Legacy_SC_AddConst(LCheck, result); // JVAL: 20220104 - Dynamically add const
  end;
end;


function Legacy_Info_FindStatesFromSprite(const ASp: string): TDNumberList;
var
  LSpr: string;
  LSpr_idx: integer;
  LFrm: integer;
  LI: integer;
  LSp_idx: integer;
begin
  result := TDNumberList.Create;

  if length(ASp) = 4 then
  begin
    LSpr := TDelphiRoutines.strupper(ASp);
    LSpr_idx := Ord(LSpr[1]) +
               Ord(LSpr[2]) shl 8 +
               Ord(LSpr[3]) shl 16 +
               Ord(LSpr[4]) shl 24;

    LSp_idx := -1;
    for LI := 0 to numsprites - 1 do
      if sprnames[LI] = LSpr_idx then
      begin
        LSp_idx := LI;
        break;
      end;
    if LSp_idx = -1 then
      exit;

    for LI := 0 to numstates - 1 do
    begin
      if states[LI].sprite = LSp_idx then
        result.Add(LI)
    end;

    exit;
  end;

  if length(ASp) = 5 then
  begin
    LSpr := TDelphiRoutines.strupper(ASp[1] + ASp[2] + ASp[3] + ASp[4]);
    LSpr_idx := Ord(LSpr[1]) +
               Ord(LSpr[2]) shl 8 +
               Ord(LSpr[3]) shl 16 +
               Ord(LSpr[4]) shl 24;

    LSp_idx := -1;
    for LI := 0 to numsprites - 1 do
      if sprnames[LI] = LSpr_idx then
      begin
        LSp_idx := LI;
        break;
      end;
    if LSp_idx = -1 then
      exit;

    LFrm := Ord(TDelphiRoutines.toupper(ASp[5])) - Ord('A');

    for LI := 0 to numstates - 1 do
    begin
      if states[LI].sprite = LSp_idx then
        if states[LI].frame and FF_FRAMEMASK = LFrm then
          result.Add(LI)
    end;

    exit;
  end;

end;


procedure Legacy_Info_InitRandomMonsters;
var
  LI: integer;
  LIdx: integer;
  LCheck: integer;
begin
  if rnd_monstersinitialized then
    exit;

{$IF DEFINED(HERETIC)}
  if G_PlayingEngineVersion > VERSION110 then
  begin
    rnd_monsters[0].check := 90;
    rnd_monsters[1].check := 120;
    rnd_monsters[2].check := 220;
    rnd_monsters[3].check := 1000;
  end
  else
  begin
    rnd_monsters[0].check := 80;
    rnd_monsters[1].check := 400;
    rnd_monsters[2].check := 1200;
    rnd_monsters[3].check := 2500;
  end;
{$ELSEIF DEFINED(HEXEN)}
{  rnd_monsters[0].check := 290;
  rnd_monsters[1].check := 360;
  rnd_monsters[2].check := 400;
  rnd_monsters[3].check := 2000;}
  rnd_monsters[0].check := 1000000;
  rnd_monsters[1].check := 1000000;
  rnd_monsters[2].check := 1000000;
  rnd_monsters[3].check := 1000000;
{$ELSE}
  rnd_monsters[0].check := 80;
  rnd_monsters[1].check := 400;
  rnd_monsters[2].check := 1200;
  rnd_monsters[3].check := 2500;
{$ENDIF}
  rnd_monsters[4].check := MAXINT;

  for LI := 0 to NUMMONSTERSCATEGORIES - 1 do
    rnd_monsters[LI].list := TDNumberList.Create;

  rnd_monstersinitialized := true;

  for LI := 0 to nummobjtypes - 1 do
    if Legacy_Info_IsMonster(LI) and Legacy_ValidThing(mobjinfo[LI].doomednum) then
    begin
      LCheck := mobjinfo[LI].spawnhealth;
      LIdx := 0;
      while (LIdx < NUMMONSTERSCATEGORIES) and (LCheck >= rnd_monsters[LIdx].check) do
        inc(LIdx);
      rnd_monsters[LIdx].list.Add(LI);
    end;
end;


procedure Legacy_Info_ShutDownRandomMonsters;
var
  LI: integer;
begin
  if not rnd_monstersinitialized then
    exit;

  for LI := 0 to NUMMONSTERSCATEGORIES - 1 do
    FreeAndNil(rnd_monsters[LI].list);

  rnd_monstersinitialized := false;
end;


function Legacy_Info_SelectRandomMonster(AType: integer): integer;
var
  LIdx: integer;
  LCheck: integer;
{$IFNDEF HEXEN}
  LI: integer;
{$ENDIF}
begin
  LCheck := mobjinfo[AType].spawnhealth;
  LIdx := 0;
  while (LIdx < NUMMONSTERSCATEGORIES) and (LCheck >= rnd_monsters[LIdx].check) do
    inc(LIdx);
{$IFNDEF HEXEN}

  for LI := 0 to Legacy_SystemRandomSeed - 1 do
    Legacy_NRandom;
{$ENDIF}

  result := rnd_monsters[LIdx].list[Legacy_NRandom mod rnd_monsters[LIdx].list.Count];
end;


function Legacy_Info_IsMonster(AType: integer): boolean;
begin
{$IFDEF HEXEN}
  result := (mobjinfo[AType].doomednum > MAXPLAYERS) and      // Not player
            (mobjinfo[AType].doomednum <> 9100) and           // Not player
            (mobjinfo[AType].doomednum <> 9101) and           // Not player
            (mobjinfo[AType].doomednum <> 9102) and           // Not player
            (mobjinfo[AType].doomednum <> 9103) and           // Not player
            (mobjinfo[AType].flags and MF_SHOOTABLE <> 0) and // Shootable
            (mobjinfo[AType].flags and MF_COUNTKILL <> 0);    // Count kill or can attack
{$ELSE}
  result := (mobjinfo[AType].doomednum > MAXPLAYERS) and // Not player
            (mobjinfo[AType].flags and MF_SHOOTABLE <> 0) and  // Shootable
            ((mobjinfo[AType].flags and MF_COUNTKILL <> 0) or (mobjinfo[AType].missilestate <> 0) or (mobjinfo[AType].meleestate <> 0));  // Count kill or can attack
{$ENDIF}
end;


function Legacy_P_GetStateFromName(const AActor: Pmobj_t; const AS1: string): integer;
var
  LS, LSt: string;
  LFw, LSw: string;
  LPps, LPpp, LPpb: integer;

  function _stindex(const ASss: string): integer;
  var
    LSss1, LSss2: string;
    LP, LIdx: integer;
    LInf: Pmobjinfo_t;
  begin
    result := legacy_statenames.IndexOfToken(ASss);
    if result >= 0 then
      exit;

    LSss1 := TDelphiRoutines.strupper(ASss);

    LP := Pos('::', LSss1);
    if LP < 2 then // eg allow "goto ::spawn"
      LInf := AActor.info
    else
    begin
      LSss2 := TDelphiRoutines.strtrim(Copy(LSss1, 1, LP - 1));
      LSss1 := Copy(LSss1, LP + 2, Length(LSss1) - LP - 3);
      if LSss2 = 'SUPER' then
        LIdx := AActor.info.inheritsfrom
      else
        LIdx := Legacy_Info_GetMobjNumForName(LSss2);
      if (LIdx >= 0) and (LIdx < nummobjtypes) then
        LInf := @mobjinfo[LIdx]
      else if LSss2 = 'SELF' then // eg allow "goto self::spawn"
        LInf := AActor.info
      else
        LInf := nil;
    end;

    if Assigned(LInf) then
    begin
      if LSss1 = 'SPAWN' then
      begin
        result := LInf.spawnstate;
        exit;
      end
      else if LSss1 = 'SEE' then
      begin
        result := LInf.seestate;
        exit;
      end
      else if LSss1 = 'MELEE' then
      begin
        result := LInf.meleestate;
        exit;
      end
      else if LSss1 = 'MISSILE' then
      begin
        result := LInf.missilestate;
        exit;
      end
      else if LSss1 = 'MISSILE' then
      begin
        result := LInf.missilestate;
        exit;
      end
      else if LSss1 = 'PAIN' then
      begin
        result := LInf.painstate;
        exit;
      end
      else if LSss1 = 'DEATH' then
      begin
        result := LInf.deathstate;
        exit;
      end
      else if LSss1 = 'XDEATH' then
      begin
        result := LInf.xdeathstate;
        exit;
      end
      else if LSss1 = 'RAISE' then
      begin
        result := LInf.raisestate;
        exit;
      end
      else if LSss1 = 'CRASH' then
      begin
        result := LInf.crashstate;
        exit;
      end
      else if LSss1 = 'CRUSH' then
      begin
        result := LInf.crushstate;
        exit;
      end
      else if LSss1 = 'INTERACT' then
      begin
        result := LInf.interactstate;
        exit;
      end
    end;

    LSss1 := 'S_' + TDelphiRoutines.strupper(AActor.info.name) + '_' + ASss;
    result := legacy_statenames.IndexOfToken(LSss1);
    if result < 0 then
      if TDelphiRoutines.StrIsLongWord(AS1) then
        result := TDelphiRoutines.atoi(AS1);
  end;

begin
  LS := Legacy_EvalString(AS1);
  LSt := TDelphiRoutines.strupper(TDelphiRoutines.strtrim(LS));
  LPps := TDelphiRoutines.CharPos('+', LSt);
  LPpp := TDelphiRoutines.CharPos('-', LSt);
  LPpb := TDelphiRoutines.CharPos(' ', LSt);
  if (LPpb = 0) and (LPpp = 0) and (LPps = 0) then
  begin
    Result := _stindex(LSt);
    Exit;
  end
  else
  // JVAL: 20170927 evaluate small expressions
  //       20191003 rewritten, fixed
  begin
    LSt := TDelphiRoutines.strremovespaces(LSt);
    LPps := TDelphiRoutines.CharPos('+', LSt);
    LPpp := TDelphiRoutines.CharPos('-', LSt);
    if LPps > 0 then
    begin
      TDelphiRoutines.splitstring_ch(LSt, LFw, LSw, '+');
      Result := _stindex(LFw) + TDelphiRoutines.atoi(LSw, 0);
      Exit;
    end;
    if LPpp > 0 then
    begin
      TDelphiRoutines.splitstring_ch(LSt, LFw, LSw, '-');
      Result := _stindex(LFw) - TDelphiRoutines.atoi(LSw, 0);
      Exit;
    end;
  end;
  Result := -1; // JVAL: No match
end;


function Legacy_P_GetStateFromNameWithOffsetCheck(const AActor: Pmobj_t; const AS1: string): integer;
var
  LS: string;
  LCheck: string;
begin
  LS := Legacy_EvalString(AS1);
  LCheck := LS;
  if LCheck = '' then
  begin
    Result := 0;
    Exit;
  end;

  if LCheck[1] in ['-', '+'] then
    Delete(LCheck, 1, 1);

  if TDelphiRoutines.StrIsLongWord(LCheck) then
    Result := ((integer(AActor.state) - integer(states)) div SizeOf(state_t)) + TDelphiRoutines.atoi(LS)
  else
    Result := Legacy_P_GetStateFromName(AActor, LS);
end;


end.