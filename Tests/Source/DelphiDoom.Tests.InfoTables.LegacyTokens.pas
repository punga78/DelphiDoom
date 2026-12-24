{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the info and script tables - the old token lists       }
{  and constants                                                               }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// The code of IdTech1\Base\sc_tokens.pas and of the table of constants of IdTech1\Base\sc_consts.pas as it was
// before issue #185 (commit 63a151cc), copied line by line. The warnings that went to
// I_Warning are collected in LegacyConstWarnings.
unit DelphiDoom.Tests.InfoTables.LegacyTokens;

interface

uses
  d_delphi;

type
  TLegacyTokenList = class(TDStringList)
  public
    function IndexOfToken(const AText: string): Integer; virtual;
    function AllTokensWithIndex: TDStringList;
  end;

function Legacy_EvalueateIntToken(const AToken: string; const AA: array of string): integer;

procedure Legacy_InitConsts;
procedure Legacy_ShutDownConsts;
function Legacy_AddConst(const AName: string; const AValue: integer): boolean;
function Legacy_GetConst(const AName: string; var AValue: integer): boolean;

var
  LegacyConstWarnings: TDStringList;

implementation

const
  CONSTSHASHSIZE = 16;

var
  constshashtable: array[0..CONSTSHASHSIZE - 1] of TDStringList;

function TLegacyTokenList.IndexOfToken(const AText: string): Integer;
var
  LI, LJ: integer;
  LList: TDStringList;
  LStmp, LStmp2: string;
begin
  result := IndexOf(AText);
  if result > -1 then
    exit;

  LList := TDStringList.Create;

  for LI := 0 to Count - 1 do
  begin
    LStmp := Strings[LI];
    if TDelphiRoutines.CharPos(',', LStmp) > 0 then
    begin
      LStmp2 := '';
      for LJ := 1 to Length(LStmp) do
        if LStmp[LJ] = ',' then
          LStmp2 := LStmp2 + #13#10
        else
          LStmp2 := LStmp2 + LStmp[LJ];
      LStmp := TDelphiRoutines.strtrim(LStmp2);
      if LStmp <> '' then
      begin
        LList.Text := LStmp;
        for LJ := 0 to LList.Count - 1 do
          LList.Strings[LJ] := TDelphiRoutines.strtrim(LList.Strings[LJ]);
        if LList.IndexOf(AText) > -1 then
        begin
          LList.Free;
          result := LI;
          exit;
        end;
      end;
    end;
  end;
  LList.Free;
end;

function TLegacyTokenList.AllTokensWithIndex: TDStringList;
var
  LI, LJ: integer;
  LList: TDStringList;
  LStmp, LStmp2: string;
begin
  Result := TDStringList.Create;

  LList := TDStringList.Create;
  for LI := 0 to Count - 1 do
  begin
    LStmp := Strings[LI];
    if TDelphiRoutines.CharPos(',', LStmp) = 0 then
      Result.AddObject(TDelphiRoutines.strtrim(LStmp), TInteger.Create(LI))
    else
    begin
      LStmp2 := '';
      for LJ := 1 to Length(LStmp) do
        if LStmp[LJ] = ',' then
          LStmp2 := LStmp2 + #13#10
        else
          LStmp2 := LStmp2 + LStmp[LJ];
      LStmp := TDelphiRoutines.strtrim(LStmp2);
      if LStmp <> '' then
      begin
        LList.Text := LStmp;
        for LJ := 0 to LList.Count - 1 do
          Result.AddObject(TDelphiRoutines.strtrim(LList.Strings[LJ]), TInteger.Create(LI));
      end;
    end;
  end;
  LList.Free;
end;

function Legacy_EvalueateIntToken(const AToken: string; const AA: array of string): integer;
var
  LI: integer;
  LTt: TLegacyTokenList;
begin
  LI := TDelphiRoutines.atoi(AToken);
  if TDelphiRoutines.itoa(LI) = AToken then
  begin
    result := LI;
    exit;
  end;

  LTt := TLegacyTokenList.Create;
  for LI := Low(AA) to High(AA) do
    LTt.Add(AA[LI]);
  result := LTt.IndexOfToken(AToken);
  LTt.Free;
end;

function _hash(const AText: string): integer;
var
  LLen: integer;
begin
  LLen := Length(AText);
  result := (LLen + Ord(AText[1]) + Ord(AText[LLen])) and (CONSTSHASHSIZE - 1);
end;

procedure Legacy_InitConsts;
var
  LI: integer;
begin
  for LI := 0 to CONSTSHASHSIZE - 1 do
    constshashtable[LI] := TDStringList.Create;
  LegacyConstWarnings := TDStringList.Create;
end;

procedure Legacy_ShutDownConsts;
var
  LI, LJ: integer;
begin
  for LI := 0 to CONSTSHASHSIZE - 1 do
  begin
    for LJ := 0 to constshashtable[LI].Count - 1 do
      constshashtable[LI].Objects[LJ].Free;
    constshashtable[LI].Free;
  end;
  LegacyConstWarnings.Free;
end;

function Legacy_AddConst(const AName: string; const AValue: integer): boolean;
var
  LUToken: string;
  LHash: integer;
begin
  LUToken := TDelphiRoutines.strupper(TDelphiRoutines.strtrim(AName));
  if LUToken = '' then
  begin
    LegacyConstWarnings.Add('empty ' + TDelphiRoutines.itoa(AValue));
    result := false;
    exit;
  end;

  LHash := _hash(LUToken);
  if constshashtable[LHash].IndexOf(LUToken) >= 0 then
  begin
    LegacyConstWarnings.Add('twice ' + AName + ' ' + TDelphiRoutines.itoa(AValue));
    result := false;
    exit;
  end;

  constshashtable[LHash].AddObject(LUToken, TInteger.Create(AValue));
  result := true;
end;

function Legacy_GetConst(const AName: string; var AValue: integer): boolean;
var
  LUToken: string;
  LHash: integer;
  LIdx: integer;
begin
  LUToken := TDelphiRoutines.strupper(TDelphiRoutines.strtrim(AName));
  if LUToken = '' then
  begin
    result := false;
    exit;
  end;

  LHash := _hash(LUToken);
  LIdx := constshashtable[LHash].IndexOf(LUToken);
  if LIdx >= 0 then
  begin
    AValue := (constshashtable[LHash].Objects[LIdx] as TInteger).intnum;
    result := true;
    exit;
  end;

  result := false;
end;

end.
