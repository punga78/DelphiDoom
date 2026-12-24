{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the info and script tables - the old text routines     }
{  of deh_base                                                                 }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// DEH_CStringToString, DEH_StringValue and the name rules of DEH_AmmoType, DEH_WeaponType and
// DEH_PlayerClass of IdTech1\Base\deh_base.pas as they were before issue #185 (commit 63a151cc), copied
// line by line; the three type functions take the token list as a parameter instead of a global
unit DelphiDoom.Tests.InfoTables.LegacyDeh;

interface

uses
  System.SysUtils,
  d_delphi;

function Legacy_DEH_CStringToString(const AText: string): string;
function Legacy_DEH_StringValue(const AText: string): string;
function Legacy_DEH_AmmoType(const AStr: string; const AAmmotype_tokens: TDStringList): integer;
function Legacy_DEH_WeaponType(const AStr: string; const AWeapontype_tokens: TDStringList): integer;
function Legacy_DEH_PlayerClass(const AStr: string; const APlayerclass_tokens: TDStringList): integer;

implementation

function Legacy_DEH_CStringToString(const AText: string): string;
var
  LI, LLen: integer;
begin
  result := '';
  if AText = '' then
  begin
    exit;
  end;

  result := AText[1];

  LLen := Length(AText);
  for LI := 2 to LLen do
  begin
    if AText[LI] = 'N' then
    begin
      if (Length(result) > 0) and (result[Length(result)] = '\') then
      begin
        result[Length(result)] := #13;
        result := result + #10
      end
      else
        result := result + 'N'
    end
    else if AText[LI] = 'R' then
    begin
      if (Length(result) > 0) and (result[Length(result)] = '\') then
        SetLength(result, Length(result) - 1)
      else
        result := result + 'R';
    end
    else if AText[LI] = #10 then
    begin
      if (Length(result) > 0) and (result[Length(result)] <> #13) then
        result := result + #13#10
      else
        result := result + #10;
    end
    else
      result := result + AText[LI];
  end;
end;

function Legacy_DEH_StringValue(const AText: string): string;
var
  LI: integer;
begin
  result := '';
  for LI := 1 to Length(AText) do
  begin
    if TDelphiRoutines.toupper(AText[LI]) in ['A'..'Z', '1'..'9', '0'] then
      result := result + TDelphiRoutines.toupper(AText[LI]);
  end;
end;

function Legacy_DEH_AmmoType(const AStr: string; const AAmmotype_tokens: TDStringList): integer;
var
  LStmp: string;
begin
  if not Assigned(AAmmotype_tokens) then
  begin
    result := TDelphiRoutines.atoi(AStr, -1);
    exit;
  end;

  if TDelphiRoutines.StrIsInteger(AStr) then
  begin
    result := TDelphiRoutines.atoi(AStr, -1);
    exit;
  end;

  LStmp := TDelphiRoutines.strupper(AStr);
  if not TDelphiRoutines.Pos1('AM_', LStmp) then
    LStmp := LStmp + 'AM_';

  result := AAmmotype_tokens.IndexOf(LStmp);
end;

function Legacy_DEH_WeaponType(const AStr: string; const AWeapontype_tokens: TDStringList): integer;
var
  LStmp: string;
begin
  if not Assigned(AWeapontype_tokens) then
  begin
    result := TDelphiRoutines.atoi(AStr, -1);
    exit;
  end;

  if TDelphiRoutines.StrIsInteger(AStr) then
  begin
    result := TDelphiRoutines.atoi(AStr, -1);
    exit;
  end;

  LStmp := TDelphiRoutines.strupper(AStr);
  if not TDelphiRoutines.Pos1('WP_', LStmp) then
    LStmp := LStmp + 'WP_';

  result := AWeapontype_tokens.IndexOf(LStmp);
end;

function Legacy_DEH_PlayerClass(const AStr: string; const APlayerclass_tokens: TDStringList): integer;
var
  LStmp: string;
begin
  if not Assigned(APlayerclass_tokens) then
  begin
    result := TDelphiRoutines.atoi(AStr, -1);
    exit;
  end;

  if TDelphiRoutines.StrIsInteger(AStr) then
  begin
    result := TDelphiRoutines.atoi(AStr, -1);
    exit;
  end;

  LStmp := TDelphiRoutines.strupper(AStr);
  if not TDelphiRoutines.Pos1('PCLASS_', LStmp) then
    LStmp := LStmp + 'PCLASS_';

  result := APlayerclass_tokens.IndexOf(LStmp);
end;

end.
