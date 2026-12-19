{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idInventory (ammo and weapons)            }
{                                                                              }
{  Reduced port of Doom 3 (id Software): game\Player.cpp (the ammo_, inclip_   }
{  and weapon stats of idInventory::Give, WeaponIndexForAmmoClass, HasAmmo,    }
{  UseAmmo) and                                                                }
{  Weapon.cpp (idWeapon::GetAmmoNumForName). Health, armor and the items by    }
{  name stay in TD3Player.                                                     }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.Inventory;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.Entity;

const
  /// <summary>AMMO_NUMTYPES</summary>
  D3_AMMO_NUMTYPES = 16;
  /// <summary>MAX_WEAPONS</summary>
  D3_MAX_WEAPONS = 16;

type
  /// <summary>
  ///   The ammo and the weapons of idInventory. The kinds of ammo come from the entityDef <c>ammo_types</c>, the
  ///   limits (<c>max_ammo_*</c>) and the slots (<c>def_weaponN</c>) from the keys of the player.
  /// </summary>
  TD3Inventory = class
  strict private
    FWorld: ID3EntityWorld;
    FPlayerArgs: TIdDict;
    FAmmo: array[0..D3_AMMO_NUMTYPES - 1] of Integer;
    FClip: array[0..D3_MAX_WEAPONS - 1] of Integer;
    FWeapons: Integer;
    function WeaponName(const ASlot: Integer): AnsiString;
    function WeaponIndexForAmmoClass(const AAmmoName: AnsiString): Integer;
    function GiveWeapon(const AWeaponName: AnsiString): Boolean;
    function IsWeaponAllowed(const AWeaponName: AnsiString): Boolean;
  public
    /// <summary>
    ///   No ammo, no weapon and every clip at -1. The dictionary is the one of the player and is not owned.
    /// </summary>
    constructor Create(const AWorld: ID3EntityWorld; const APlayerArgs: TIdDict);
    /// <summary>
    ///   idWeapon::GetAmmoNumForName: the number of that kind of ammo in <c>ammo_types</c> (0 for an empty name). An
    ///   error if the def is missing, the kind is unknown or its number is out of range.
    /// </summary>
    function AmmoIndex(const AAmmoName: AnsiString): Integer;
    /// <summary>
    ///   An <c>ammo_</c> stat of idInventory::Give. False if the player already holds <c>max_(stat)</c> of it: a
    ///   player with no such key takes none.
    /// </summary>
    function GiveAmmo(const AStatName, AValue: AnsiString): Boolean;
    /// <summary>
    ///   An <c>inclip_</c> stat, without the prefix: sets the clip of the first weapon that uses that ammo, if any
    /// </summary>
    procedure SetClipForAmmo(const AAmmoName, AValue: AnsiString);
    /// <summary>
    ///   The <c>weapon</c> stat: a list of class names separated by commas, each of them one of the
    ///   <c>def_weaponN</c> of the player (an error otherwise). True if at least one new weapon was taken.
    /// </summary>
    function GiveWeapons(const AValue: AnsiString): Boolean;
    /// <summary>inventory.ammo[ i ]</summary>
    function AmmoCount(const AIndex: Integer): Integer;
    /// <summary>inventory.clip[ slot ]: -1 until a value is given</summary>
    function ClipAmmo(const ASlot: Integer): Integer;
    /// <summary>True if the bit of that slot is set</summary>
    function HasWeapon(const ASlot: Integer): Boolean;
    /// <summary>
    ///   idInventory::HasAmmo( type, amount ): -1 (always allowed) for no kind of ammo, no amount or an infinite
    ///   ammo (below zero), else how many shots of that amount the player can fire
    /// </summary>
    function HasAmmo(const AAmmoType, AAmount: Integer): Integer;
    /// <summary>idInventory::UseAmmo: false if there is not enough; an infinite ammo stays</summary>
    function UseAmmo(const AAmmoType, AAmount: Integer): Boolean;
    /// <summary>inventory.ammo[ i ] = value (below zero: infinite)</summary>
    procedure SetAmmoCount(const AIndex, AValue: Integer);
    /// <summary>inventory.weapons: one bit for each slot</summary>
    property Weapons: Integer read FWeapons;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Text.Strings, DelphiDoom.Scanner.IdCNumbers, DelphiDoom.D3Game.Intf;

const
  D3_AMMO_TYPES_DEF = 'ammo_types';

  SNoAmmoTypes = 'Could not find entity definition for ''ammo_types''' + #10;
  SUnknownAmmo = 'Unknown ammo type ''%s''';
  SAmmoOutOfRange = 'Ammo type ''%s'' value out of range.  Maximum ammo types is %d.' + #10;
  SUnknownWeapon = 'Unknown weapon ''%s''';

constructor TD3Inventory.Create(const AWorld: ID3EntityWorld; const APlayerArgs: TIdDict);
var
  LSlot: Integer;
begin
  inherited Create;
  FWorld := AWorld;
  FPlayerArgs := APlayerArgs;
  for LSlot := 0 to D3_MAX_WEAPONS - 1 do
    FClip[LSlot] := -1;
end;

function TD3Inventory.AmmoIndex(const AAmmoName: AnsiString): Integer;
var
  LDef: ID3EntityDef;
begin
  LDef := FWorld.FindEntityDef(D3_AMMO_TYPES_DEF);
  if not Assigned(LDef) then
    FWorld.Error(SNoAmmoTypes);

  if AAmmoName = '' then
    Exit(0);

  if not LDef.GetDict.GetInt(AAmmoName, '-1', Result) then
    FWorld.Error(AnsiString(Format(SUnknownAmmo, [string(AAmmoName)])));

  if (Result < 0) or (Result >= D3_AMMO_NUMTYPES) then
    FWorld.Error(AnsiString(Format(SAmmoOutOfRange, [string(AAmmoName), D3_AMMO_NUMTYPES])));
end;

function TD3Inventory.GiveAmmo(const AStatName, AValue: AnsiString): Boolean;
var
  LIndex: Integer;
  LMaximum: Integer;
  LAmount: Integer;
begin
  LIndex := AmmoIndex(AStatName);
  LMaximum := FPlayerArgs.GetInt('max_' + AStatName, '0');
  if FAmmo[LIndex] >= LMaximum then
    Exit(False);

  LAmount := TIdCNumbers.Atoi(AValue);
  if LAmount <> 0 then
  begin
    FAmmo[LIndex] := FAmmo[LIndex] + LAmount;
    if (LMaximum > 0) and (FAmmo[LIndex] > LMaximum) then
      FAmmo[LIndex] := LMaximum;
  end;
  Result := True;
end;

function TD3Inventory.WeaponName(const ASlot: Integer): AnsiString;
begin
  Result := FPlayerArgs.GetString(AnsiString('def_weapon' + IntToStr(ASlot)));
end;

function TD3Inventory.WeaponIndexForAmmoClass(const AAmmoName: AnsiString): Integer;
var
  LSlot: Integer;
  LName: AnsiString;
  LDef: ID3EntityDef;
begin
  for LSlot := 0 to D3_MAX_WEAPONS - 1 do
  begin
    LName := WeaponName(LSlot);
    if LName = '' then
      Continue;
    LDef := FWorld.FindEntityDef(LName);
    if Assigned(LDef) and (TIdStrings.Icmp(AAmmoName, LDef.GetDict.GetString('ammoType')) = 0) then
      Exit(LSlot);
  end;
  Result := -1;
end;

procedure TD3Inventory.SetClipForAmmo(const AAmmoName, AValue: AnsiString);
var
  LSlot: Integer;
begin
  LSlot := WeaponIndexForAmmoClass(AAmmoName);
  // set, don't add; the clip size is not checked
  if LSlot >= 0 then
    FClip[LSlot] := TIdCNumbers.Atoi(AValue);
end;

function TD3Inventory.IsWeaponAllowed(const AWeaponName: AnsiString): Boolean;
var
  LWorldEntity: TD3Entity;
begin
  // the original has always a world here; a game with no worldspawn forbids nothing
  LWorldEntity := FWorld.GetWorldEntity;
  Result := (not Assigned(LWorldEntity)) or (not LWorldEntity.SpawnArgs.GetBool('no_Weapons')) or
    (AWeaponName = 'weapon_fists') or (AWeaponName = 'weapon_soulcube');
end;

function TD3Inventory.GiveWeapon(const AWeaponName: AnsiString): Boolean;
var
  LSlot: Integer;
begin
  // the comparison is case sensitive; an empty name is the first slot with no key, as in the original
  LSlot := 0;
  while (LSlot < D3_MAX_WEAPONS) and (WeaponName(LSlot) <> AWeaponName) do
    Inc(LSlot);
  if LSlot >= D3_MAX_WEAPONS then
    FWorld.Error(AnsiString(Format(SUnknownWeapon, [string(AWeaponName)])));

  Result := IsWeaponAllowed(AWeaponName) and not HasWeapon(LSlot);
  if Result then
    FWeapons := FWeapons or (1 shl LSlot);
end;

function TD3Inventory.GiveWeapons(const AValue: AnsiString): Boolean;
var
  LStart: Integer;
  LComma: Integer;
  LLength: Integer;
begin
  Result := False;
  LStart := 1;
  // the strchr loop of the original: an empty value and a trailing comma give an empty name
  repeat
    LComma := Pos(AnsiString(','), AValue, LStart);
    if LComma > 0 then
      LLength := LComma - LStart
    else
      LLength := MaxInt;
    if GiveWeapon(Copy(AValue, LStart, LLength)) then
      Result := True;
    LStart := LComma + 1;
  until LComma = 0;
end;

function TD3Inventory.AmmoCount(const AIndex: Integer): Integer;
begin
  Result := FAmmo[AIndex];
end;

function TD3Inventory.ClipAmmo(const ASlot: Integer): Integer;
begin
  Result := FClip[ASlot];
end;

function TD3Inventory.HasWeapon(const ASlot: Integer): Boolean;
begin
  Result := (FWeapons and (1 shl ASlot)) <> 0;
end;

function TD3Inventory.HasAmmo(const AAmmoType, AAmount: Integer): Integer;
begin
  // always allow weapons that don't use ammo to fire
  if (AAmmoType = 0) or (AAmount = 0) then
    Exit(-1);
  // check if we have infinite ammo
  if FAmmo[AAmmoType] < 0 then
    Exit(-1);
  // return how many shots we can fire
  Result := FAmmo[AAmmoType] div AAmount;
end;

function TD3Inventory.UseAmmo(const AAmmoType, AAmount: Integer): Boolean;
begin
  // HasAmmo gives -1 (true in the original) for an infinite ammo
  if HasAmmo(AAmmoType, AAmount) = 0 then
    Exit(False);
  // take an ammo away if not infinite (ammoPredictTime is of the network clients)
  if FAmmo[AAmmoType] >= 0 then
    Dec(FAmmo[AAmmoType], AAmount);
  Result := True;
end;

procedure TD3Inventory.SetAmmoCount(const AIndex, AValue: Integer);
begin
  FAmmo[AIndex] := AValue;
end;

end.
