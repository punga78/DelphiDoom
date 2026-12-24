{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the info and script tables - the old parameter list    }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// The code of IdTech1\Base\sc_params.pas as it was before issue #185 (commit 63a151cc), copied line by
// line (renamed TLegacyParamList and Legacy_EvalString). Only the world around it is replaced:
// N_Random is Legacy_NRandomSource, and the functions that read the map, the world and the custom
// parameters, which the old code never reached, are stubs.
unit DelphiDoom.Tests.InfoTables.LegacyParams;
interface

uses
  System.SysUtils,
  d_delphi,
  DelphiDoom.Scanner.ContextEvaluator.Intf;

const
  FRACBITS = 16;
  FRACUNIT = 1 shl FRACBITS;

type
  fixed_t = integer;
  TLegacyRandomSource = reference to function: integer;
  Pmobjcustomparam_t = ^mobjcustomparam_t;
  mobjcustomparam_t = record
    value: integer;
  end;
  Pmobj_t = ^mobj_t;
  mobj_t = record
    target: Pmobj_t;
    master: Pmobj_t;
    tracer: Pmobj_t;
  end;

// The random numbers of the old N_Random, given by the test
var
  Legacy_NRandomSource: TLegacyRandomSource;

function Legacy_NRandom: integer;
function FloatToFixed(const AF: float): fixed_t;

const
  GLBF_MAP_STRING = 1;
  GLBF_MAP_INTEGER = 2;
  GLBF_MAP_FLOAT = 3;
  GLBF_WORLD_STRING = 4;
  GLBF_WORLD_INTEGER = 5;
  GLBF_WORLD_FLOAT = 6;
  GLBF_MOBJ_CUSTOMPARM = 7;
  GLBF_MOBJ_TARGETCUSTOMPARM = 8;
  GLBF_RANDOM = 9;
  GLBF_FRANDOM = 10;
  GLBF_EVALUATE = 11;
  GLBF_MOBJ_MASTERCUSTOMPARM = 12;
  GLBF_MOBJ_TRACERCUSTOMPARM = 13;
  GLBF_FORCE_EVALUATE = 14;

const
  CPFLG_FLOATSTRING = 1;

type
  customparam_t = record
    s_param: string[255];
    i_param: integer;
    i_parm1, i_parm2: integer;
    f_param: single;
    f_parm1, f_parm2: single;
    fx_param: fixed_t;
    globalidx: integer;
    computed: boolean;
    flags: integer;
  end;
  customparam_tArray = array[0..$FFF] of customparam_t;
  Pcustomparam_tArray = ^customparam_tArray;

  TLegacyParamList = class
  private
    FList: Pcustomparam_tArray;
    FNumItems: integer;
    FActor: pointer;
    FDeclaration: string;
    FEvaluator: IContextExpressionEvaluator;
    function Evaluator: IContextExpressionEvaluator;
  protected
    function GetIsComputed(AIndex: integer): boolean; virtual;
    function GetInteger(AIndex: integer): integer; virtual;
    procedure PutInteger(AIndex: integer; const AValue: integer); virtual;
    function GetFloat(AIndex: integer): single; virtual;
    procedure PutFloat(AIndex: integer; const AValue: single); virtual;
    function GetFixed(AIndex: integer): fixed_t; virtual;
    function GetMBF21Fixed(AIndex: integer): fixed_t; virtual;
    function GetBool(AIndex: integer): boolean; virtual;
    function GetString(AIndex: integer): string; virtual;
    function GetEvaluateString(AIndex: integer): string; virtual;
  public
    /// <summary>
    ///   AEvaluator reads the expressions of the parameters (the one that the composition root
    ///   gives to the DEHACKED applier); it may be nil only for a list of numbers, that never
    ///   asks it (P_CheckStateArgs)
    /// </summary>
    constructor Create(const ATx: string; const AEvaluator: IContextExpressionEvaluator); virtual;
    destructor Destroy; override;
    procedure AddParam(const AParmtype: integer; const AValue: string); virtual;
    property Count: integer read FNumItems;
    property IsComputed[index: integer]: boolean read GetIsComputed;
    property IntVal[index: integer]: integer read GetInteger write PutInteger;
    property FloatVal[index: integer]: single read GetFloat write PutFloat;
    property FixedVal[index: integer]: fixed_t read GetFixed;
    property MBF21FixedVal[index: integer]: fixed_t read GetMBF21Fixed;
    property BoolVal[index: integer]: boolean read GetBool;
    property StrVal[index: integer]: string read GetString;
    property EvaluateStrVal[index: integer]: string read GetEvaluateString;
    property Declaration: string read FDeclaration;
    property Actor: pointer read FActor write FActor;
  end;

//==============================================================================
//
// Legacy_EvalString
//
//==============================================================================
function Legacy_EvalString(const AToken: string): string;

implementation

uses
  DelphiDoom.Scanner.Text;

const
  SNoEvaluator = 'no evaluator';

function Legacy_NRandom: integer;
begin
  result := Legacy_NRandomSource();
end;

function FloatToFixed(const AF: float): fixed_t;
begin
  result := Round(AF * FRACUNIT);
end;

// The old code read the map and world variables and the custom parameters of the actor for the
// kinds GLBF_MAP_* and so on, that it never stored: they are not reachable, stubs for the compiler
function PS_GetMapStr(const AX: string): string;
begin
  result := '';
end;

function PS_GetMapInt(const AX: string): integer;
begin
  result := 0;
end;

function PS_GetMapFloat(const AX: string): float;
begin
  result := 0.0;
end;

function PS_GetWorldStr(const AX: string): string;
begin
  result := '';
end;

function PS_GetWorldInt(const AX: string): integer;
begin
  result := 0;
end;

function PS_GetWorldFloat(const AX: string): float;
begin
  result := 0.0;
end;

function P_GetMobjCustomParam(const AActor1: pointer; const AName1: string): Pmobjcustomparam_t;
begin
  result := nil;
end;

//==============================================================================
//
// TLegacyParamList.Evaluator
//
//==============================================================================
function TLegacyParamList.Evaluator: IContextExpressionEvaluator;
begin
  if not Assigned(FEvaluator) then
    raise Exception.Create(SNoEvaluator);
  result := FEvaluator;
end;

//==============================================================================
//
// TLegacyParamList.Create
//
//==============================================================================
constructor TLegacyParamList.Create(const ATx: string; const AEvaluator: IContextExpressionEvaluator);
var
  LI, LJ: integer;
  LOk: boolean;
  LToken: string;
  LUtoken: string;
  LLst: TArray<string>;
  LLstparam: TDStringList;
begin
  FList := nil;
  FNumItems := 0;
  FActor := nil;
  FDeclaration := ATx;
  FEvaluator := AEvaluator;

  LLst := TScannerText.ParamsToList(ATx);

  for LI := 0 to High(LLst) do
  begin
    if TDelphiRoutines.StrIsInteger(LLst[LI]) then
    begin
      AddParam(0, LLst[LI])
    end
    else if TDelphiRoutines.StrIsFloat(LLst[LI]) then
    begin
      AddParam(0, LLst[LI])
    end
    else if TScannerText.IsStringInQuotes(LLst[LI]) then
    begin
      AddParam(0, Copy(LLst[LI], 2, length(LLst[LI]) - 2));
    end
    else
    begin
      LLstparam := TDelphiRoutines.wordstolist(LLst[LI], [' ', #13, #10, #9, #7, '(', ',', ')', '[', ']']);

      if LLstparam.Count > 0 then
      begin
        LToken := TDelphiRoutines.strupper(LLstparam[0]);
        LUtoken := TDelphiRoutines.strupper(LToken);
        if LUtoken = 'RANDOM' then
        begin
          if LLstparam.Count <= 3 then
          begin
            LOk := true;
            for LJ := 1 to LLstparam.Count - 1 do
              LOk := LOk and TDelphiRoutines.StrIsInteger(LLstparam[LJ]);
            if LOk then
              AddParam(GLBF_RANDOM, 'RANDOM ' + LLstparam[1] + ' ' + LLstparam[2])
            else
              AddParam(GLBF_EVALUATE, LLst[LI]);
          end
          else
            AddParam(GLBF_EVALUATE, LLst[LI]);
        end
        else if (LUtoken = 'FRANDOM') or (LUtoken = 'FLOATRANDOM') then
        begin
          if LLstparam.Count <= 3 then
          begin
            LOk := true;
            for LJ := 1 to LLstparam.Count - 1 do
              LOk := LOk and TDelphiRoutines.StrIsFloat(LLstparam[LJ]);
            if LOk then
              AddParam(GLBF_FRANDOM, 'FRANDOM ' + LLstparam[1] + ' ' + LLstparam[2])
            else
              AddParam(GLBF_EVALUATE, LLst[LI]);
          end
          else
            AddParam(GLBF_EVALUATE, LLst[LI]);
        end
        else if LUtoken = 'EVAL' then
          AddParam(GLBF_FORCE_EVALUATE, LLst[LI])
        else if (LUtoken = 'MAPSTR') or
                (LUtoken = 'WORLDSTR') or
                (LUtoken = 'MAPINT') or
                (LUtoken = 'WORLDINT') or
                (LUtoken = 'MAPFLOAT') or
                (LUtoken = 'WORLDFLOAT') or
                (LUtoken = 'CUSTOMPARAM') or
                (LUtoken = 'TARGETCUSTOMPARAM') or
                (LUtoken = 'MASTERCUSTOMPARAM') or
                (LUtoken = 'TRACERCUSTOMPARAM') then
        begin
          LOk := false;
          if LLstparam.Count = 2 then
            if TScannerText.IsStringInQuotes(LLstparam[1]) then
              LOk := true;
          if LOk then
          begin
            if LUtoken = 'MAPSTR' then
              AddParam(GLBF_MAP_STRING, 'MAPSTR ' + TDelphiRoutines.RemoveQuotesFromString(LLstparam[1]))
            else if LUtoken = 'WORLDSTR' then
              AddParam(GLBF_WORLD_STRING, 'WORLDSTR ' + TDelphiRoutines.RemoveQuotesFromString(LLstparam[1]))
            else if LUtoken = 'MAPINT' then
              AddParam(GLBF_MAP_INTEGER, 'MAPINT ' + TDelphiRoutines.RemoveQuotesFromString(LLstparam[1]))
            else if LUtoken = 'WORLDINT' then
              AddParam(GLBF_WORLD_INTEGER, 'WORLDINT ' + TDelphiRoutines.RemoveQuotesFromString(LLstparam[1]))
            else if LUtoken = 'MAPFLOAT' then
              AddParam(GLBF_MAP_FLOAT, 'MAPFLOAT ' + TDelphiRoutines.RemoveQuotesFromString(LLstparam[1]))
            else if LUtoken = 'WORLDFLOAT' then
              AddParam(GLBF_WORLD_FLOAT, 'WORLDFLOAT ' + TDelphiRoutines.RemoveQuotesFromString(LLstparam[1]))
            else if LUtoken = 'CUSTOMPARAM' then
              AddParam(GLBF_MOBJ_CUSTOMPARM, 'CUSTOMPARAM ' + TDelphiRoutines.RemoveQuotesFromString(LLstparam[1]))
            else if LUtoken = 'TARGETCUSTOMPARAM' then
              AddParam(GLBF_MOBJ_TARGETCUSTOMPARM, 'TARGETCUSTOMPARAM ' + TDelphiRoutines.RemoveQuotesFromString(LLstparam[1]))
            else if LUtoken = 'MASTERCUSTOMPARAM' then
              AddParam(GLBF_MOBJ_MASTERCUSTOMPARM, 'MASTERCUSTOMPARAM ' + TDelphiRoutines.RemoveQuotesFromString(LLstparam[1]))
            else if LUtoken = 'TRACERCUSTOMPARAM' then
              AddParam(GLBF_MOBJ_TRACERCUSTOMPARM, 'TRACERCUSTOMPARAM ' + TDelphiRoutines.RemoveQuotesFromString(LLstparam[1]))
          end
          else
          begin
            AddParam(GLBF_EVALUATE, LLst[LI]);
          end;
        end
        else
        begin
          if (LLstparam.Count = 1) and not Evaluator.IsSingleToken(LLstparam[0]) then
            AddParam(0, LLstparam[0])
          else
            AddParam(GLBF_EVALUATE, LLst[LI]);
        end;

      end;

      LLstparam.Free;
    end;
  end;

end;

//==============================================================================
//
// TLegacyParamList.Destroy
//
//==============================================================================
destructor TLegacyParamList.Destroy;
begin
  if FNumItems > 0 then
    TDelphiRoutines.realloc(pointer(FList), FNumItems * SizeOf(customparam_t), 0);
end;

//==============================================================================
//
// TLegacyParamList.AddParam
//
//==============================================================================
procedure TLegacyParamList.AddParam(const AParmtype: integer; const AValue: string);
var
  LIval: integer;
  LFval: single;
  LToken, LToken1, LToken2: string;
  LUtoken: string;
begin
  TDelphiRoutines.realloc(pointer(FList), FNumItems * SizeOf(customparam_t), (FNumItems + 1) * SizeOf(customparam_t));
  FList[FNumItems].flags := 0;
  TDelphiRoutines.splitstring_ch(AValue, LToken1, LToken);
  LUtoken := TDelphiRoutines.strupper(LToken1);
  if (LUtoken = 'RANDOM') and (AParmtype = GLBF_RANDOM) then
  begin
    FList[FNumItems].globalidx := GLBF_RANDOM;
    FList[FNumItems].s_param := ShortString('');
    FList[FNumItems].computed := false;
    if LToken = '' then
    begin
      FList[FNumItems].i_parm1 := 0;
      FList[FNumItems].i_parm2 := 255;
    end
    else
    begin
      TDelphiRoutines.splitstring_ch(LToken, LToken1, LToken2);
      if LToken2 = '' then
      begin
        FList[FNumItems].i_parm1 := 0;
        FList[FNumItems].i_parm2 := TDelphiRoutines.atoi(LToken1, 255);
      end
      else
      begin
        FList[FNumItems].i_parm1 := TDelphiRoutines.atoi(LToken1, 0);
        FList[FNumItems].i_parm2 := TDelphiRoutines.atoi(LToken2, 255);
      end;
    end;
  end
  else if ((LUtoken = 'FRANDOM') or (LUtoken = 'FLOATRANDOM')) and (AParmtype = GLBF_FRANDOM) then
  begin
    FList[FNumItems].globalidx := GLBF_FRANDOM;
    FList[FNumItems].s_param := ShortString('');
    FList[FNumItems].computed := false;
    if LToken = '' then
    begin
      FList[FNumItems].f_parm1 := 0;
      FList[FNumItems].f_parm2 := 255;
    end
    else
    begin
      TDelphiRoutines.splitstring_ch(LToken, LToken1, LToken2);
      if LToken2 = '' then
      begin
        FList[FNumItems].f_parm1 := 0;
        FList[FNumItems].f_parm2 := TDelphiRoutines.atof(LToken1, 255);
      end
      else
      begin
        FList[FNumItems].f_parm1 := TDelphiRoutines.atof(LToken1, 0);
        FList[FNumItems].f_parm2 := TDelphiRoutines.atof(LToken2, 255);
      end;
    end;
  end
  else if (LUtoken = 'EVAL') and (AParmtype = GLBF_FORCE_EVALUATE) then
  begin
    FList[FNumItems].globalidx := GLBF_FORCE_EVALUATE;
    FList[FNumItems].computed := false;
    FList[FNumItems].s_param := ShortString(AValue);
  end
  else
  begin
    if (LUtoken = 'MAPSTR') and (AParmtype = GLBF_MAP_STRING) then
    begin
      FList[FNumItems].globalidx := GLBF_MAP_STRING;
      FList[FNumItems].s_param := ShortString(LToken);
    end
    else if (LUtoken = 'WORLDSTR') and (AParmtype = GLBF_WORLD_STRING) then
    begin
      FList[FNumItems].globalidx := GLBF_WORLD_STRING;
      FList[FNumItems].s_param := ShortString(LToken);
    end
    else if (LUtoken = 'MAPINT') and (AParmtype = GLBF_MAP_INTEGER) then
    begin
      FList[FNumItems].globalidx := GLBF_MAP_INTEGER;
      FList[FNumItems].s_param := ShortString(LToken);
    end
    else if (LUtoken = 'WORLDINT') and (AParmtype = GLBF_WORLD_INTEGER) then
    begin
      FList[FNumItems].globalidx := GLBF_WORLD_INTEGER;
      FList[FNumItems].s_param := ShortString(LToken);
    end
    else if (LUtoken = 'MAPFLOAT') and (AParmtype = GLBF_MAP_FLOAT) then
    begin
      FList[FNumItems].globalidx := GLBF_MAP_FLOAT;
      FList[FNumItems].s_param := ShortString(LToken);
    end
    else if (LUtoken = 'WORLDFLOAT') and (AParmtype = GLBF_WORLD_FLOAT) then
    begin
      FList[FNumItems].globalidx := GLBF_WORLD_FLOAT;
      FList[FNumItems].s_param := ShortString(LToken);
    end
    else if (LUtoken = 'CUSTOMPARAM') and (AParmtype = GLBF_MOBJ_CUSTOMPARM) then
    begin
      FList[FNumItems].globalidx := GLBF_MOBJ_CUSTOMPARM;
      FList[FNumItems].s_param := ShortString(LToken);
    end
    else if (LUtoken = 'TARGETCUSTOMPARAM') and (AParmtype = GLBF_MOBJ_TARGETCUSTOMPARM) then
    begin
      FList[FNumItems].globalidx := GLBF_MOBJ_TARGETCUSTOMPARM;
      FList[FNumItems].s_param := ShortString(LToken);
    end
    else if (LUtoken = 'MASTERCUSTOMPARAM') and (AParmtype = GLBF_MOBJ_MASTERCUSTOMPARM) then
    begin
      FList[FNumItems].globalidx := GLBF_MOBJ_MASTERCUSTOMPARM;
      FList[FNumItems].s_param := ShortString(LToken);
    end
    else if (LUtoken = 'TRACERCUSTOMPARAM') and (AParmtype = GLBF_MOBJ_TRACERCUSTOMPARM) then
    begin
      FList[FNumItems].globalidx := GLBF_MOBJ_TRACERCUSTOMPARM;
      FList[FNumItems].s_param := ShortString(LToken);
    end
    else
    begin
      FList[FNumItems].globalidx := AParmtype;
      FList[FNumItems].s_param := ShortString(AValue);
      if TDelphiRoutines.StrIsFloat(AValue) then
        if not TDelphiRoutines.StrIsInteger(AValue) then
          FList[FNumItems].flags := FList[FNumItems].flags or CPFLG_FLOATSTRING;
    end;
    if AParmtype = 0 then
    begin
      FList[FNumItems].globalidx := 0;
      LIval := TDelphiRoutines.atoi(AValue);
      FList[FNumItems].i_param := LIval;
      FList[FNumItems].computed := TDelphiRoutines.itoa(LIval) = AValue;
      if FList[FNumItems].computed then
      begin
        FList[FNumItems].f_param := LIval;
        FList[FNumItems].fx_param := LIval * FRACUNIT;
      end
      else
      begin
        LFval := TDelphiRoutines.atof(AValue);
        FList[FNumItems].f_param := LFval;
        FList[FNumItems].fx_param := round(LFval * FRACUNIT);
        FList[FNumItems].computed := TDelphiRoutines.ftoa(LIval) = AValue;
      end;
    end
    else
    begin
      FList[FNumItems].globalidx := GLBF_EVALUATE;
      FList[FNumItems].computed := false;
      FList[FNumItems].s_param := ShortString(AValue);
    end;
  end;

  inc(FNumItems);
end;

//==============================================================================
//
// TLegacyParamList.GetIsComputed
//
//==============================================================================
function TLegacyParamList.GetIsComputed(AIndex: integer): boolean;
begin
  result := FList[AIndex].computed;
end;

//==============================================================================
//
// TLegacyParamList.GetInteger
//
//==============================================================================
function TLegacyParamList.GetInteger(AIndex: integer): integer;
var
  LParm: Pmobjcustomparam_t;
begin
  if (AIndex >= 0) and (AIndex < FNumItems) then
  begin
    case FList[AIndex].globalidx of
      GLBF_RANDOM:
        result := FList[AIndex].i_parm1 + (Legacy_NRandom * (FList[AIndex].i_parm2 - FList[AIndex].i_parm1 + 1)) div 256;
      GLBF_FRANDOM:
        result := round(FList[AIndex].f_parm1 + (Legacy_NRandom * (FList[AIndex].f_parm2 - FList[AIndex].f_parm1 + 1)) / 256);
      GLBF_EVALUATE,
      GLBF_FORCE_EVALUATE:
        result := round(TDelphiRoutines.atof(Evaluator.Evaluate(FActor, string(FList[AIndex].s_param))));
      GLBF_MAP_STRING:
        result := TDelphiRoutines.atoi(PS_GetMapStr(string(FList[AIndex].s_param)), 0);
      GLBF_MAP_INTEGER:
        result := PS_GetMapInt(string(FList[AIndex].s_param));
      GLBF_MAP_FLOAT:
        result := round(PS_GetMapFloat(string(FList[AIndex].s_param)));
      GLBF_WORLD_STRING:
        result := TDelphiRoutines.atoi(PS_GetWorldStr(string(FList[AIndex].s_param)), 0);
      GLBF_WORLD_INTEGER:
        result := PS_GetWorldInt(string(FList[AIndex].s_param));
      GLBF_WORLD_FLOAT:
        result := round(PS_GetWorldFloat(string(FList[AIndex].s_param)));
      GLBF_MOBJ_CUSTOMPARM:
        begin
          result := 0;
          if Assigned(FActor) then
          begin
            LParm := P_GetMobjCustomParam(FActor, string(FList[AIndex].s_param));
            if Assigned(LParm) then
              result := LParm.value;
          end;
        end;
      GLBF_MOBJ_TARGETCUSTOMPARM:
        begin
          result := 0;
          if Assigned(FActor) then
            if Assigned(Pmobj_t(FActor).target) then
            begin
              LParm := P_GetMobjCustomParam(Pmobj_t(FActor).target, string(FList[AIndex].s_param));
              if Assigned(LParm) then
                result := LParm.value;
            end;
        end;
      GLBF_MOBJ_MASTERCUSTOMPARM:
        begin
          result := 0;
          if Assigned(FActor) then
            if Assigned(Pmobj_t(FActor).master) then
            begin
              LParm := P_GetMobjCustomParam(Pmobj_t(FActor).master, string(FList[AIndex].s_param));
              if Assigned(LParm) then
                result := LParm.value;
            end;
        end;
      GLBF_MOBJ_TRACERCUSTOMPARM:
        begin
          result := 0;
          if Assigned(FActor) then
            if Assigned(Pmobj_t(FActor).tracer) then
            begin
              LParm := P_GetMobjCustomParam(Pmobj_t(FActor).tracer, string(FList[AIndex].s_param));
              if Assigned(LParm) then
                result := LParm.value;
            end;
        end;
    else
      result := FList[AIndex].i_param;
    end;
  end
  else
    result := 0;
end;

//==============================================================================
//
// TLegacyParamList.PutInteger
//
//==============================================================================
procedure TLegacyParamList.PutInteger(AIndex: integer; const AValue: integer);
begin
  if (AIndex >= 0) and (AIndex < FNumItems) then
  begin
    FList[AIndex].i_param := AValue;
    { -----------------------------
     old code:
    FList[index].computed := true;
    FList[index].israndom := false;
    -------------------------------}
    if FList[AIndex].globalidx = 0 then
      FList[AIndex].computed := true;
  end;
end;

//==============================================================================
//
// TLegacyParamList.GetFloat
//
//==============================================================================
function TLegacyParamList.GetFloat(AIndex: integer): single;
var
  LParm: Pmobjcustomparam_t;
begin
  if (AIndex >= 0) and (AIndex < FNumItems) then
  begin
    case FList[AIndex].globalidx of
      GLBF_RANDOM:
        result := (FList[AIndex].i_parm1 * FRACUNIT + Legacy_NRandom * (FList[AIndex].i_parm2 - FList[AIndex].i_parm1 + 1) * 256) / FRACUNIT;
      GLBF_FRANDOM:
        result := (FList[AIndex].f_parm1 * FRACUNIT + Legacy_NRandom * (FList[AIndex].f_parm2 - FList[AIndex].f_parm1 + 1) * 256) / FRACUNIT;
      GLBF_EVALUATE,
      GLBF_FORCE_EVALUATE:
        result := TDelphiRoutines.atof(Evaluator.Evaluate(FActor, string(FList[AIndex].s_param)));
      GLBF_MAP_STRING:
        result := TDelphiRoutines.atof(PS_GetMapStr(string(FList[AIndex].s_param)), 0.0);
      GLBF_MAP_INTEGER:
        result := PS_GetMapInt(string(FList[AIndex].s_param));
      GLBF_MAP_FLOAT:
        result := PS_GetMapFloat(string(FList[AIndex].s_param));
      GLBF_WORLD_STRING:
        result := TDelphiRoutines.atof(PS_GetWorldStr(string(FList[AIndex].s_param)), 0.0);
      GLBF_WORLD_INTEGER:
        result := PS_GetWorldInt(string(FList[AIndex].s_param));
      GLBF_WORLD_FLOAT:
        result := PS_GetWorldFloat(string(FList[AIndex].s_param));
      GLBF_MOBJ_CUSTOMPARM:
        begin
          result := 0.0;
          if Assigned(FActor) then
          begin
            LParm := P_GetMobjCustomParam(FActor, string(FList[AIndex].s_param));
            if Assigned(LParm) then
              result := LParm.value;
          end;
        end;
      GLBF_MOBJ_TARGETCUSTOMPARM:
        begin
          result := 0.0;
          if Assigned(FActor) then
            if Assigned(Pmobj_t(FActor).target) then
            begin
              LParm := P_GetMobjCustomParam(Pmobj_t(FActor).target, string(FList[AIndex].s_param));
              if Assigned(LParm) then
                result := LParm.value;
            end;
        end;
      GLBF_MOBJ_MASTERCUSTOMPARM:
        begin
          result := 0.0;
          if Assigned(FActor) then
            if Assigned(Pmobj_t(FActor).master) then
            begin
              LParm := P_GetMobjCustomParam(Pmobj_t(FActor).master, string(FList[AIndex].s_param));
              if Assigned(LParm) then
                result := LParm.value;
            end;
        end;
      GLBF_MOBJ_TRACERCUSTOMPARM:
        begin
          result := 0.0;
          if Assigned(FActor) then
            if Assigned(Pmobj_t(FActor).tracer) then
            begin
              LParm := P_GetMobjCustomParam(Pmobj_t(FActor).tracer, string(FList[AIndex].s_param));
              if Assigned(LParm) then
                result := LParm.value;
            end;
        end;
    else
      result := FList[AIndex].f_param;
    end;
  end
  else
    result := 0.0;
end;

//==============================================================================
//
// TLegacyParamList.PutFloat
//
//==============================================================================
procedure TLegacyParamList.PutFloat(AIndex: integer; const AValue: float);
begin
  if (AIndex >= 0) and (AIndex < FNumItems) then
  begin
    FList[AIndex].f_param := AValue;
    FList[AIndex].fx_param := round(AValue * FRACUNIT);
    {----------------------------
    old code:
    FList[index].computed := true;
    FList[index].israndom := false;
    -------------------------------}
    if FList[AIndex].globalidx = 0 then
      FList[AIndex].computed := true;
  end;
end;

//==============================================================================
//
// TLegacyParamList.GetFixed
//
//==============================================================================
function TLegacyParamList.GetFixed(AIndex: integer): fixed_t;
var
  LParm: Pmobjcustomparam_t;
begin
  if (AIndex >= 0) and (AIndex < FNumItems) then
  begin
    case FList[AIndex].globalidx of
      GLBF_RANDOM:
        result := FList[AIndex].i_parm1 * FRACUNIT + Legacy_NRandom * (FList[AIndex].i_parm2 - FList[AIndex].i_parm1 + 1) * 256;
      GLBF_FRANDOM:
        result := round(FList[AIndex].f_parm1 * FRACUNIT + Legacy_NRandom * (FList[AIndex].f_parm2 - FList[AIndex].f_parm1 + 1) * 256);
      GLBF_EVALUATE,
      GLBF_FORCE_EVALUATE:
        result := round(TDelphiRoutines.atof(Evaluator.Evaluate(FActor, string(FList[AIndex].s_param))) * FRACUNIT);
      GLBF_MAP_STRING:
        result := round(TDelphiRoutines.atof(PS_GetMapStr(string(FList[AIndex].s_param)), 0.0) * FRACUNIT);
      GLBF_MAP_INTEGER:
        result := PS_GetMapInt(string(FList[AIndex].s_param)) * FRACUNIT;
      GLBF_MAP_FLOAT:
        result := round(PS_GetMapFloat(string(FList[AIndex].s_param)) * FRACUNIT);
      GLBF_WORLD_STRING:
        result := round(TDelphiRoutines.atof(PS_GetWorldStr(string(FList[AIndex].s_param)), 0.0) * FRACUNIT);
      GLBF_WORLD_INTEGER:
        result := PS_GetWorldInt(string(FList[AIndex].s_param)) * FRACUNIT;
      GLBF_WORLD_FLOAT:
        result := round(PS_GetWorldFloat(string(FList[AIndex].s_param)) * FRACUNIT);
      GLBF_MOBJ_CUSTOMPARM:
        begin
          result := 0;
          if Assigned(FActor) then
          begin
            LParm := P_GetMobjCustomParam(FActor, string(FList[AIndex].s_param));
            if Assigned(LParm) then
              result := LParm.value * FRACUNIT;
          end;
        end;
      GLBF_MOBJ_TARGETCUSTOMPARM:
        begin
          result := 0;
          if Assigned(FActor) then
            if Assigned(Pmobj_t(FActor).target) then
            begin
              LParm := P_GetMobjCustomParam(Pmobj_t(FActor).target, string(FList[AIndex].s_param));
              if Assigned(LParm) then
                result := LParm.value * FRACUNIT;
            end;
        end;
      GLBF_MOBJ_MASTERCUSTOMPARM:
        begin
          result := 0;
          if Assigned(FActor) then
            if Assigned(Pmobj_t(FActor).master) then
            begin
              LParm := P_GetMobjCustomParam(Pmobj_t(FActor).master, string(FList[AIndex].s_param));
              if Assigned(LParm) then
                result := LParm.value * FRACUNIT;
            end;
        end;
      GLBF_MOBJ_TRACERCUSTOMPARM:
        begin
          result := 0;
          if Assigned(FActor) then
            if Assigned(Pmobj_t(FActor).tracer) then
            begin
              LParm := P_GetMobjCustomParam(Pmobj_t(FActor).tracer, string(FList[AIndex].s_param));
              if Assigned(LParm) then
                result := LParm.value * FRACUNIT;
            end;
        end;
    else
      result := FList[AIndex].fx_param;
    end;
  end
  else
    result := 0;
end;

//==============================================================================
//
// TLegacyParamList.GetMBF21Fixed
//
//==============================================================================
function TLegacyParamList.GetMBF21Fixed(AIndex: integer): fixed_t;
begin
  if (AIndex >= 0) and (AIndex < FNumItems) then
  begin
    if FList[AIndex].flags and CPFLG_FLOATSTRING <> 0 then
      result := FloatToFixed(TDelphiRoutines.atof(string(FList[AIndex].s_param)))
    else
      result := GetInteger(AIndex);
  end
  else
    result := 0;
end;

//==============================================================================
//
// TLegacyParamList.GetBool
//
//==============================================================================
function TLegacyParamList.GetBool(AIndex: integer): boolean;
var
  LRet: string;
begin
  if (AIndex >= 0) and (AIndex < FNumItems) then
  begin
    LRet := Evaluator.Evaluate(FActor, string(FList[AIndex].s_param));
    result := TDelphiRoutines.strupper(TDelphiRoutines.RemoveQuotesFromString(LRet)) = 'TRUE';
  end
  else
    result := false;
end;

//==============================================================================
//
// TLegacyParamList.GetString
//
//==============================================================================
function TLegacyParamList.GetString(AIndex: integer): string;
var
  LParm: Pmobjcustomparam_t;
begin
  if (AIndex >= 0) and (AIndex < FNumItems) then
  begin
    case FList[AIndex].globalidx of
      GLBF_FORCE_EVALUATE:
        result := TDelphiRoutines.RemoveQuotesFromString(Evaluator.Evaluate(FActor, string(FList[AIndex].s_param)));
      GLBF_MAP_STRING:
        result := PS_GetMapStr(string(FList[AIndex].s_param));
      GLBF_MAP_INTEGER:
        result := TDelphiRoutines.itoa(PS_GetMapInt(string(FList[AIndex].s_param)));
      GLBF_MAP_FLOAT:
        result := TDelphiRoutines.ftoa(PS_GetMapFloat(string(FList[AIndex].s_param)));
      GLBF_WORLD_STRING:
        result := PS_GetWorldStr(string(FList[AIndex].s_param));
      GLBF_WORLD_INTEGER:
        result := TDelphiRoutines.itoa(PS_GetWorldInt(string(FList[AIndex].s_param)));
      GLBF_WORLD_FLOAT:
        result := TDelphiRoutines.ftoa(PS_GetWorldFloat(string(FList[AIndex].s_param)));
      GLBF_MOBJ_CUSTOMPARM:
        begin
          result := '';
          if Assigned(FActor) then
          begin
            LParm := P_GetMobjCustomParam(FActor, string(FList[AIndex].s_param));
            if Assigned(LParm) then
              result := TDelphiRoutines.itoa(LParm.value);
          end;
        end;
      GLBF_MOBJ_TARGETCUSTOMPARM:
        begin
          result := '';
          if Assigned(FActor) then
            if Assigned(Pmobj_t(FActor).target) then
            begin
              LParm := P_GetMobjCustomParam(Pmobj_t(FActor).target, string(FList[AIndex].s_param));
              if Assigned(LParm) then
                result := TDelphiRoutines.itoa(LParm.value);
            end;
        end;
      GLBF_MOBJ_MASTERCUSTOMPARM:
        begin
          result := '';
          if Assigned(FActor) then
            if Assigned(Pmobj_t(FActor).master) then
            begin
              LParm := P_GetMobjCustomParam(Pmobj_t(FActor).master, string(FList[AIndex].s_param));
              if Assigned(LParm) then
                result := TDelphiRoutines.itoa(LParm.value);
            end;
        end;
      GLBF_MOBJ_TRACERCUSTOMPARM:
        begin
          result := '';
          if Assigned(FActor) then
            if Assigned(Pmobj_t(FActor).tracer) then
            begin
              LParm := P_GetMobjCustomParam(Pmobj_t(FActor).tracer, string(FList[AIndex].s_param));
              if Assigned(LParm) then
                result := TDelphiRoutines.itoa(LParm.value);
            end;
        end;
      else
        result := TDelphiRoutines.RemoveQuotesFromString(string(FList[AIndex].s_param));
    end;
  end
  else
    result := '';
end;

//==============================================================================
//
// TLegacyParamList.GetEvaluateString
//
//==============================================================================
function TLegacyParamList.GetEvaluateString(AIndex: integer): string;
var
  LParm: Pmobjcustomparam_t;
begin
  if (AIndex >= 0) and (AIndex < FNumItems) then
  begin
    case FList[AIndex].globalidx of
      GLBF_EVALUATE,
      GLBF_FORCE_EVALUATE:
        result := TDelphiRoutines.RemoveQuotesFromString(Evaluator.Evaluate(FActor, string(FList[AIndex].s_param)));
      GLBF_MAP_STRING:
        result := PS_GetMapStr(string(FList[AIndex].s_param));
      GLBF_MAP_INTEGER:
        result := TDelphiRoutines.itoa(PS_GetMapInt(string(FList[AIndex].s_param)));
      GLBF_MAP_FLOAT:
        result := TDelphiRoutines.ftoa(PS_GetMapFloat(string(FList[AIndex].s_param)));
      GLBF_WORLD_STRING:
        result := PS_GetWorldStr(string(FList[AIndex].s_param));
      GLBF_WORLD_INTEGER:
        result := TDelphiRoutines.itoa(PS_GetWorldInt(string(FList[AIndex].s_param)));
      GLBF_WORLD_FLOAT:
        result := TDelphiRoutines.ftoa(PS_GetWorldFloat(string(FList[AIndex].s_param)));
      GLBF_MOBJ_CUSTOMPARM:
        begin
          result := '';
          if Assigned(FActor) then
          begin
            LParm := P_GetMobjCustomParam(FActor, string(FList[AIndex].s_param));
            if Assigned(LParm) then
              result := TDelphiRoutines.itoa(LParm.value);
          end;
        end;
      GLBF_MOBJ_TARGETCUSTOMPARM:
        begin
          result := '';
          if Assigned(FActor) then
            if Assigned(Pmobj_t(FActor).target) then
            begin
              LParm := P_GetMobjCustomParam(Pmobj_t(FActor).target, string(FList[AIndex].s_param));
              if Assigned(LParm) then
                result := TDelphiRoutines.itoa(LParm.value);
            end;
        end;
      GLBF_MOBJ_MASTERCUSTOMPARM:
        begin
          result := '';
          if Assigned(FActor) then
            if Assigned(Pmobj_t(FActor).master) then
            begin
              LParm := P_GetMobjCustomParam(Pmobj_t(FActor).master, string(FList[AIndex].s_param));
              if Assigned(LParm) then
                result := TDelphiRoutines.itoa(LParm.value);
            end;
        end;
      GLBF_MOBJ_TRACERCUSTOMPARM:
        begin
          result := '';
          if Assigned(FActor) then
            if Assigned(Pmobj_t(FActor).tracer) then
            begin
              LParm := P_GetMobjCustomParam(Pmobj_t(FActor).tracer, string(FList[AIndex].s_param));
              if Assigned(LParm) then
                result := TDelphiRoutines.itoa(LParm.value);
            end;
        end;
      else
        result := TDelphiRoutines.RemoveQuotesFromString(string(FList[AIndex].s_param));
    end;
  end
  else
    result := '';
end;

//==============================================================================
//
// Legacy_EvalString
//
//==============================================================================
function Legacy_EvalString(const AToken: string): string;
var
  LSl: TDStringList;
  LR1, LR2: integer;
begin
  if AToken = '' then
  begin
    Result := '';
    Exit;
  end;

  if TDelphiRoutines.toupper(AToken[1]) = 'R' then // Speedup Hack :)
  begin
    LSl := TDelphiRoutines.wordstolist(AToken, ['(', ')', ' ', ',', '[', ']']);
    if LSl.Count > 1 then
    begin
      if TDelphiRoutines.strupper(LSl.strings[0]) = 'RANDOMPICK' then
      begin
        LSl.Delete(0);
        Result := TDelphiRoutines.RemoveQuotesFromString(LSl.Strings[Legacy_NRandom mod LSl.Count]);
        LSl.Free;
        Exit;
      end
      else if TDelphiRoutines.strupper(LSl.strings[0]) = 'RANDOM' then
      begin
        if LSl.Count > 2 then
        begin
          LR1 := TDelphiRoutines.atoi(LSl.strings[1]);
          LR2 := TDelphiRoutines.atoi(LSl.strings[2]);
        end
        else if LSl.count = 2 then
        begin
          LR1 := 0;
          LR2 := TDelphiRoutines.atoi(LSl.strings[1]);
        end
        else
        begin
          LR1 := 0;
          LR2 := 255;
        end;
        Result := TDelphiRoutines.itoa(LR1 + (Legacy_NRandom * (LR2 - LR1 + 1)) div 256);
        LSl.Free;
        Exit;
      end;
    end;
    LSl.Free;
  end;

  Result := TDelphiRoutines.RemoveQuotesFromString(AToken);
end;

end.