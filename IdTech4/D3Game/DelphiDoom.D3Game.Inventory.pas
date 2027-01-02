{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idInventory (ammo and weapons)            }
{                                                                              }
{  Reduced port of Doom 3 (id Software): game\Player.cpp (the ammo_, inclip_   }
{  and weapon stats of idInventory::Give, WeaponIndexForAmmoClass, HasAmmo,    }
{  UseAmmo, HasAmmo( weapon ), MaxAmmoForAmmoClass, the ammo and weapon part   }
{  of RestoreInventory) and Weapon.cpp (idWeapon::GetAmmoNumForName,           }
{  GetAmmoNameForNum, GetAmmoPickupNameForNum). Health, armor and the items by }
{  name stay in TD3Player; the pickups and pulses of the hud in TD3PlayerHud.  }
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
  DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.SaveGame.Intf;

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
    FFirstNewWeapon: Integer;
    function WeaponName(const ASlot: Integer): AnsiString;
    function WeaponIndexForAmmoClass(const AAmmoName: AnsiString): Integer;
    function GiveWeapon(const AWeaponName: AnsiString; out ASlot: Integer): Boolean;
    function GiveWeaponList(const AValue: AnsiString; const AIdealWeapon: PInteger): Boolean;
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
    function GiveWeapons(const AValue: AnsiString): Boolean; overload;
    /// <summary>
    ///   The <c>weapon</c> stat with the <c>idealWeapon</c> of idInventory::Give: each weapon taken becomes the ideal
    ///   one (<c>ui_autoSwitch</c>, on by default)
    /// </summary>
    function GiveWeapons(const AValue: AnsiString; var AIdealWeapon: Integer): Boolean; overload;
    /// <summary>
    ///   The ammo and weapon part of idInventory::RestoreInventory: each kind of ammo of <c>ammo_types</c> takes the
    ///   key of its name, the weapons are <c>weapon_bits</c> and then the <c>weapon</c> stat of the value given (the
    ///   key <c>weapon</c>, or <c>weapon_nightmare</c> at skill 3), with no ideal weapon
    /// </summary>
    procedure RestoreAmmoAndWeapons(const ADict: TIdDict; const AWeaponStat: AnsiString);
    /// <summary>
    ///   The ammo and weapon part of idInventory::GetPersistantData: the count of each kind of ammo of
    ///   <c>ammo_types</c> under its name, the weapons in <c>weapon_bits</c> (the clip is not kept)
    /// </summary>
    procedure GetPersistantAmmoAndWeapons(const ADict: TIdDict);
    /// <summary>idWeapon::GetAmmoNameForNum: the name of a kind of ammo in <c>ammo_types</c>; empty if none</summary>
    function AmmoName(const AIndex: Integer): AnsiString;
    /// <summary>
    ///   idWeapon::GetAmmoPickupNameForNum: the value of the key of the name of that kind of ammo in the entityDef
    ///   <c>ammo_names</c> (case-insensitive); empty if none. An error if the def is missing
    /// </summary>
    function AmmoPickupName(const AIndex: Integer): AnsiString;
    /// <summary>idInventory::MaxAmmoForAmmoClass: <c>max_(name)</c> of the player, 0 without the key</summary>
    function MaxAmmoForAmmoClass(const AAmmoName: AnsiString): Integer;
    /// <summary>
    ///   idInventory::HasAmmo( weapon_classname ): HasAmmo with the <c>ammoType</c> and <c>ammoRequired</c> of the
    ///   entityDef of the weapon (an error if there is none)
    /// </summary>
    function HasAmmoForWeapon(const AWeaponName: AnsiString): Integer;
    /// <summary>
    ///   idInventory::Drop with no slot: the weapon goes, with its clip and all the ammo it uses. An error if it is
    ///   not one of the <c>def_weaponN</c> of the player; an empty name is the first slot with no weapon, whose
    ///   entityDef is missing (an error too)
    /// </summary>
    procedure Drop(const AWeaponName: AnsiString);
    /// <summary>inventory.clip[ slot ] = value</summary>
    procedure SetClip(const ASlot, AValue: Integer);
    /// <summary>inventory.weapons = value</summary>
    procedure SetWeapons(const AValue: Integer);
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
    /// <summary>
    ///   The slot of the first weapon of the list that the last <c>GiveWeapons</c> gave (the newWeapon of the hud in
    ///   idInventory::Give); -1 if it gave none
    /// </summary>
    property FirstNewWeapon: Integer read FFirstNewWeapon;
    /// <summary>The ammo and weapon part of idInventory::Save: the weapon bits, every ammo, every clip</summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The restore of <c>SaveTo</c></summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Text.Strings, DelphiDoom.Scanner.IdCNumbers, DelphiDoom.D3Game.Intf;

const
  D3_AMMO_TYPES_DEF = 'ammo_types';
  D3_AMMO_NAMES_DEF = 'ammo_names';

  SNoAmmoTypes = 'Could not find entity definition for ''ammo_types''' + #10;
  SNoAmmoNames = 'Could not find entity definition for ''ammo_names''' + #10;
  SUnknownAmmo = 'Unknown ammo type ''%s''';
  SAmmoOutOfRange = 'Ammo type ''%s'' value out of range.  Maximum ammo types is %d.' + #10;
  SUnknownWeapon = 'Unknown weapon ''%s''';
  SUnknownWeaponDecl = 'Unknown weapon in decl ''%s''';

constructor TD3Inventory.Create(const AWorld: ID3EntityWorld; const APlayerArgs: TIdDict);
var
  LSlot: Integer;
begin
  inherited Create;
  FWorld := AWorld;
  FPlayerArgs := APlayerArgs;
  FFirstNewWeapon := -1;
  for LSlot := 0 to D3_MAX_WEAPONS - 1 do
    FClip[LSlot] := -1;
end;

procedure TD3Inventory.SaveTo(const ASave: ID3SaveGame);
var
  LIndex: Integer;
begin
  ASave.WriteInt(FWeapons);
  for LIndex := 0 to D3_AMMO_NUMTYPES - 1 do
    ASave.WriteInt(FAmmo[LIndex]);
  for LIndex := 0 to D3_MAX_WEAPONS - 1 do
    ASave.WriteInt(FClip[LIndex]);
end;

procedure TD3Inventory.RestoreFrom(const ARestore: ID3RestoreGame);
var
  LIndex: Integer;
begin
  FWeapons := ARestore.ReadInt;
  for LIndex := 0 to D3_AMMO_NUMTYPES - 1 do
    FAmmo[LIndex] := ARestore.ReadInt;
  for LIndex := 0 to D3_MAX_WEAPONS - 1 do
    FClip[LIndex] := ARestore.ReadInt;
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

function TD3Inventory.GiveWeapon(const AWeaponName: AnsiString; out ASlot: Integer): Boolean;
begin
  // the comparison is case sensitive; an empty name is the first slot with no key, as in the original
  ASlot := 0;
  while (ASlot < D3_MAX_WEAPONS) and (WeaponName(ASlot) <> AWeaponName) do
    Inc(ASlot);
  if ASlot >= D3_MAX_WEAPONS then
    FWorld.Error(AnsiString(Format(SUnknownWeapon, [string(AWeaponName)])));

  Result := IsWeaponAllowed(AWeaponName) and not HasWeapon(ASlot);
  if Result then
    FWeapons := FWeapons or (1 shl ASlot);
end;

function TD3Inventory.GiveWeaponList(const AValue: AnsiString; const AIdealWeapon: PInteger): Boolean;
var
  LStart: Integer;
  LComma: Integer;
  LLength: Integer;
  LSlot: Integer;
begin
  Result := False;
  FFirstNewWeapon := -1;
  LStart := 1;
  // the strchr loop of the original: an empty value and a trailing comma give an empty name
  repeat
    LComma := Pos(AnsiString(','), AValue, LStart);
    if LComma > 0 then
      LLength := LComma - LStart
    else
      LLength := MaxInt;
    if GiveWeapon(Copy(AValue, LStart, LLength), LSlot) then
    begin
      Result := True;
      if FFirstNewWeapon < 0 then
        FFirstNewWeapon := LSlot;
      // ui_autoSwitch of the user info is on by default
      if Assigned(AIdealWeapon) then
        AIdealWeapon^ := LSlot;
    end;
    LStart := LComma + 1;
  until LComma = 0;
end;

function TD3Inventory.GiveWeapons(const AValue: AnsiString): Boolean;
begin
  Result := GiveWeaponList(AValue, nil);
end;

function TD3Inventory.GiveWeapons(const AValue: AnsiString; var AIdealWeapon: Integer): Boolean;
begin
  Result := GiveWeaponList(AValue, @AIdealWeapon);
end;

procedure TD3Inventory.RestoreAmmoAndWeapons(const ADict: TIdDict; const AWeaponStat: AnsiString);
var
  LIndex: Integer;
  LName: AnsiString;
begin
  // ammo
  for LIndex := 0 to D3_AMMO_NUMTYPES - 1 do
  begin
    LName := AmmoName(LIndex);
    if LName <> '' then
      FAmmo[LIndex] := ADict.GetInt(LName);
  end;
  // weapons are stored as a number for persistant data, but as strings in the entityDef
  FWeapons := ADict.GetInt('weapon_bits', '0');
  GiveWeaponList(AWeaponStat, nil);
end;

procedure TD3Inventory.GetPersistantAmmoAndWeapons(const ADict: TIdDict);
var
  LIndex: Integer;
  LName: AnsiString;
begin
  // ammo
  for LIndex := 0 to D3_AMMO_NUMTYPES - 1 do
  begin
    LName := AmmoName(LIndex);
    if LName <> '' then
      ADict.SetInt(LName, FAmmo[LIndex]);
  end;
  // weapons
  ADict.SetInt('weapon_bits', FWeapons);
end;

function TD3Inventory.AmmoName(const AIndex: Integer): AnsiString;
var
  LDef: ID3EntityDef;
  LDict: TIdDict;
  LKeyValue: TIdKeyValue;
  LText: AnsiString;
  LIndex: Integer;
begin
  LDef := FWorld.FindEntityDef(D3_AMMO_TYPES_DEF);
  if not Assigned(LDef) then
    FWorld.Error(SNoAmmoTypes);
  LDict := LDef.GetDict;
  LText := AnsiString(IntToStr(AIndex));
  for LIndex := 0 to LDict.GetNumKeyVals - 1 do
    if LDict.TryGetKeyVal(LIndex, LKeyValue) and (LKeyValue.Value = LText) then
      Exit(LKeyValue.Key);
  Result := '';
end;

function TD3Inventory.AmmoPickupName(const AIndex: Integer): AnsiString;
var
  LDef: ID3EntityDef;
  LDict: TIdDict;
  LKeyValue: TIdKeyValue;
  LName: AnsiString;
  LIndex: Integer;
begin
  LDef := FWorld.FindEntityDef(D3_AMMO_NAMES_DEF);
  if not Assigned(LDef) then
    FWorld.Error(SNoAmmoNames);
  LDict := LDef.GetDict;
  LName := AmmoName(AIndex);
  if LName <> '' then
    for LIndex := 0 to LDict.GetNumKeyVals - 1 do
      if LDict.TryGetKeyVal(LIndex, LKeyValue) and (TIdStrings.Icmp(LKeyValue.Key, LName) = 0) then
        Exit(LKeyValue.Value);
  Result := '';
end;

function TD3Inventory.MaxAmmoForAmmoClass(const AAmmoName: AnsiString): Integer;
begin
  Result := FPlayerArgs.GetInt('max_' + AAmmoName, '0');
end;

function TD3Inventory.HasAmmoForWeapon(const AWeaponName: AnsiString): Integer;
var
  LDef: ID3EntityDef;
begin
  LDef := FWorld.FindEntityDef(AWeaponName);
  if not Assigned(LDef) then
    FWorld.Error(AnsiString(Format(SUnknownWeaponDecl, [string(AWeaponName)])));
  Result := HasAmmo(AmmoIndex(LDef.GetDict.GetString('ammoType')), LDef.GetDict.GetInt('ammoRequired'));
end;

procedure TD3Inventory.Drop(const AWeaponName: AnsiString);
var
  LSlot: Integer;
  LAmmo: Integer;
  LDef: ID3EntityDef;
begin
  LSlot := 0;
  while (LSlot < D3_MAX_WEAPONS) and (TIdStrings.Icmp(AWeaponName, WeaponName(LSlot)) <> 0) do
    Inc(LSlot);
  if LSlot >= D3_MAX_WEAPONS then
    FWorld.Error(AnsiString(Format(SUnknownWeapon, [string(AWeaponName)])));
  // remove the weapon bit, and the ammo associated with the weapon
  FWeapons := FWeapons and not (1 shl LSlot);
  LDef := FWorld.FindEntityDef(AWeaponName);
  if not Assigned(LDef) then
    FWorld.Error(AnsiString(Format(SUnknownWeaponDecl, [string(AWeaponName)])));
  LAmmo := AmmoIndex(LDef.GetDict.GetString('ammoType'));
  if LAmmo <> 0 then
  begin
    FClip[LSlot] := -1;
    FAmmo[LAmmo] := 0;
  end;
end;

procedure TD3Inventory.SetClip(const ASlot, AValue: Integer);
begin
  FClip[ASlot] := AValue;
end;

procedure TD3Inventory.SetWeapons(const AValue: Integer);
begin
  FWeapons := AValue;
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
