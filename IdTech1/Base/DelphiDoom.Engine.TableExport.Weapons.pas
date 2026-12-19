{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the weapons for the table exports                      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.Engine.TableExport.Weapons;

interface

uses
  DelphiDoom.TableExport.Types,
  DelphiDoom.TableExport.Intf;

type
  /// <summary>
  ///   The weapons of the game: one for Doom and Strife, two levels for Heretic, four classes
  ///   for Hexen, level or class first and then the weapon
  /// </summary>
  TEngineExportWeapons = class(TInterfacedObject, IExportWeaponSource)
  public
    /// <summary>
    ///   Returns the number of weapon rows to export: NUMWEAPONS for Doom and Strife, two levels of NUMWEAPONS for
    ///   Heretic, and NUMCLASSES times NUMWEAPONS for Hexen.
    /// </summary>
    function Count: Integer;
    /// <summary>
    ///   Builds the export record for row AIndex: weapon number is AIndex modulo NUMWEAPONS, with level (Heretic) or
    ///   player class (Hexen) from the quotient. Fills ammo or mana, ammo per shot and the up, down, ready, attack,
    ///   hold, flash states and MBF21 bits from the game weapon info tables.
    /// </summary>
    function Get(AIndex: Integer): TExportWeapon;
  end;

implementation

uses
  doomdef,
{$IFDEF DOOM_OR_STRIFE}
  d_items,
{$ENDIF}
{$IFDEF HERETIC}
  p_pspr_h,
  p_pspr,
  DelphiDoom.Engine.World.PspriteRules,
{$ENDIF}
{$IFDEF HEXEN}
  p_pspr_h,
  p_pspr,
  DelphiDoom.Engine.World.PspriteRules,
{$ENDIF}
  info_h;

{ TEngineExportWeapons }

function TEngineExportWeapons.Count: Integer;
begin
{$IFDEF DOOM_OR_STRIFE}
  Result := Ord(NUMWEAPONS);
{$ENDIF}
{$IFDEF HERETIC}
  Result := 2 * Ord(NUMWEAPONS);
{$ENDIF}
{$IFDEF HEXEN}
  Result := Ord(NUMCLASSES) * Ord(NUMWEAPONS);
{$ENDIF}
end;

function TEngineExportWeapons.Get(AIndex: Integer): TExportWeapon;
var
  LInfo: Pweaponinfo_t;
begin
  Result := Default(TExportWeapon);
  Result.WeaponNo := AIndex mod Ord(NUMWEAPONS);
{$IFDEF DOOM_OR_STRIFE}
  LInfo := @TItemsState.weaponinfo[Result.WeaponNo];
  Result.Numbers[wfAmmo] := Ord(LInfo.ammo);
  Result.Numbers[wfAmmoPerShot] := LInfo.ammopershot;
{$ENDIF}
{$IFDEF HERETIC}
  Result.Level := 1 + AIndex div Ord(NUMWEAPONS);
  if Result.Level = 1 then
  begin
    LInfo := @TPspriteHState.wpnlev1info[Result.WeaponNo];
    Result.Numbers[wfAmmoPerShot] := TPspriteGameRules.WeaponAmmoUsePL1[Result.WeaponNo];
  end
  else
  begin
    LInfo := @TPspriteHState.wpnlev2info[Result.WeaponNo];
    Result.Numbers[wfAmmoPerShot] := TPspriteGameRules.WeaponAmmoUsePL2[Result.WeaponNo];
  end;
  Result.Numbers[wfAmmo] := Ord(LInfo.ammo);
{$ENDIF}
{$IFDEF HEXEN}
  Result.PlayerClass := AIndex div Ord(NUMWEAPONS);
  LInfo := @TPsprHexenData.weaponinfo[Result.WeaponNo, Result.PlayerClass];
  Result.Numbers[wfAmmo] := Ord(LInfo.mana);
  Result.Numbers[wfAmmoPerShot] := TPspriteGameRules.WeaponManaUse[Result.PlayerClass, Result.WeaponNo];
{$ENDIF}
  Result.Numbers[wfUpState] := LInfo.upstate;
  Result.Numbers[wfDownState] := LInfo.downstate;
  Result.Numbers[wfReadyState] := LInfo.readystate;
  Result.Numbers[wfAttackState] := LInfo.atkstate;
  Result.Numbers[wfHoldAttackState] := LInfo.holdatkstate;
  Result.Numbers[wfFlashState] := LInfo.flashstate;
  Result.Numbers[wfMbf21Bits] := LInfo.mbf21bits;
end;

end.
