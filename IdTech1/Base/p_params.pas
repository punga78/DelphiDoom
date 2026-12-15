//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
//  DESCRIPTION:
//   Custom mobj params.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_params;

{$I Doom32.inc}

interface

type
  Pmobjcustomparam_t = ^mobjcustomparam_t;
  mobjcustomparam_t = record  // stile-ok: S06 historic name of the record
    name: string[64];
    value: integer;
    next: Pmobjcustomparam_t;
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TMobjParamRoutines = class sealed
  public
    /// <summary>Frees the list of custom parameters of a mobj</summary>
    class procedure P_RemoveMobjCustomParams(const AParm: Pmobjcustomparam_t); static;
    /// <summary>Sets a custom parameter of a mobj, adding it when missing</summary>
    class function P_SetMobjCustomParam(const AActor1: pointer; const AName1: string; const AValue: integer): Pmobjcustomparam_t; static;
    /// <summary>The custom parameter of a mobj with that name, or nil</summary>
    class function P_GetMobjCustomParam(const AActor1: pointer; const AName1: string): Pmobjcustomparam_t; static;
    /// <summary>The value of a custom parameter of a mobj, or the default</summary>
    class function P_GetMobjCustomParamValue(const AActor1: pointer; const AName1: string; const ADef: integer = 0): integer; static;
  end;

implementation

uses
  d_delphi,
  p_mobj_h,
  z_zone;

//==============================================================================
//
// P_RemoveMobjCustomParams
//
//==============================================================================
class procedure TMobjParamRoutines.P_RemoveMobjCustomParams(const AParm: Pmobjcustomparam_t);
begin
  if Assigned(AParm) then
  begin
    if Assigned(AParm.next) then
      P_RemoveMobjCustomParams(AParm.next);
    TZoneRoutines.Z_Free(AParm);
  end;
end;

//==============================================================================
//
// P_SetMobjCustomParam
//
//==============================================================================
class function TMobjParamRoutines.P_SetMobjCustomParam(const AActor1: pointer; const AName1: string; const AValue: integer): Pmobjcustomparam_t;
var
  LCheck: Pmobjcustomparam_t;
  LActor: Pmobj_t;
  LName: string;
begin
  LActor := AActor1;
  LName := TDelphiRoutines.RemoveQuotesFromString(AName1);
  LCheck := P_GetMobjCustomParam(LActor, LName);
  if not Assigned(LCheck) then
  begin
    LCheck := LActor.customparams;
    LActor.customparams := TZoneRoutines.Z_Malloc(SizeOf(mobjcustomparam_t), PU_LEVEL, nil);
    LActor.customparams.name := ShortString(TDelphiRoutines.strupper(LName));
    LActor.customparams.value := AValue;
    LActor.customparams.next := LCheck;
    result := LActor.customparams;
  end
  else
  begin
    LCheck.value := AValue;
    result := LCheck;
  end;
end;

//==============================================================================
//
// P_GetMobjCustomParam
//
//==============================================================================
class function TMobjParamRoutines.P_GetMobjCustomParam(const AActor1: pointer; const AName1: string): Pmobjcustomparam_t;
var
  LCheck: string;
  LActor: Pmobj_t;
  LName: string;
begin
  LActor := AActor1;
  if not Assigned(LActor) then
  begin
    result := nil;
    exit;
  end;
  LName := TDelphiRoutines.RemoveQuotesFromString(AName1);
  LCheck := TDelphiRoutines.strupper(LName);
  result := LActor.customparams;
  while Assigned(result) do
  begin
    if result.name = LCheck then
      Exit;
    result := result.next;
  end;
  result := nil; // JVAL: unneeded
end;

//==============================================================================
//
// P_GetMobjCustomParamValue
//
//==============================================================================
class function TMobjParamRoutines.P_GetMobjCustomParamValue(const AActor1: pointer; const AName1: string; const ADef: integer = 0): integer;
var
  LParm: Pmobjcustomparam_t;
  LActor: Pmobj_t;
  LName: string;
begin
  LActor := AActor1;
  if not Assigned(LActor) then
  begin
    result := ADef;
    exit;
  end;
  LName := TDelphiRoutines.RemoveQuotesFromString(AName1);
  LParm := P_GetMobjCustomParam(LActor, LName);
  if Assigned(LParm) then
    result := LParm.value
  else
    result := ADef;
end;

end.
