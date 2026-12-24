{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the names that the table exports write                 }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.TableExport.Names;

{$I Doom32.inc}

interface

uses
  DelphiDoom.TableExport.Types,
  DelphiDoom.TableExport.Intf;

type
  /// <summary>
  ///   The lists of flags of the patches, the enumerations of the game and the names that
  ///   the engine has for things, sounds and tokens
  /// </summary>
  TEngineExportNames = class(TInterfacedObject, IExportFlagNames, IExportEnumNames, IExportLookups)
  public
    /// <summary>
    ///   Returns the list of flag names for ASet (mobj flag words, state flags, MBF21 weapon flags) from the deh_main
    ///   lists; an empty array when the set does not exist in this game.
    /// </summary>
    function Names(ASet: TExportFlagSet): TArray<string>;
    /// <summary>
    ///   Returns how many values the enumeration AKind has in this game build (states, sprites, sounds, mobj types,
    ///   genders, render styles, weapons, ammo, Hexen player classes, songs), 0 when it does not apply.
    /// </summary>
    function Count(AKind: TExportEnum): Integer;
    /// <summary>
    ///   Returns the identifier of value AOrdinal of the enumeration AKind, read from the type information of the
    ///   enum; empty for player classes outside Hexen.
    /// </summary>
    function Name(AKind: TExportEnum; AOrdinal: Integer): string;
    /// <summary>
    ///   Returns the name of the mobj type AIndex (Info_GetMobjName).
    /// </summary>
    function ThingName(AIndex: Integer): string;
    /// <summary>
    ///   Returns the name of the sound effect number ASound (S_GetSoundNameForNum).
    /// </summary>
    function SoundName(ASound: Integer): string;
    /// <summary>
    ///   Returns the name of the blood color AColor from the translation blood table.
    /// </summary>
    function BloodName(AColor: Integer): string;
    /// <summary>
    ///   Returns the name of the group AValue in the infighting, projectile or splash groups, as AGroup selects.
    /// </summary>
    function GroupName(AGroup: TExportGroup; AValue: Integer): string;
    /// <summary>
    ///   Returns the DEH token of the render style AValue from renderstyle_tokens of deh_main.
    /// </summary>
    function RenderStyleToken(AValue: Integer): string;
    /// <summary>
    ///   Returns the name of the gender AValue as the obituary library knows it.
    /// </summary>
    function GenderToken(AValue: Integer): string;
    /// <summary>
    ///   Returns the DEH token of the ammo type AIndex from ammotype_tokens of deh_main.
    /// </summary>
    function AmmoToken(AIndex: Integer): string;
    /// <summary>
    ///   Returns the DEH token of the weapon type AIndex from weapontype_tokens of deh_main.
    /// </summary>
    function WeaponToken(AIndex: Integer): string;
    /// <summary>
    ///   Returns the token of the player class AIndex from playerclass_tokens in Hexen; an empty string in the other
    ///   games.
    /// </summary>
    function PlayerClassToken(AIndex: Integer): string;
  end;

implementation

uses
  TypInfo,
  d_delphi,
  deh_main,
  doomdef,
{$IFDEF DOOM_OR_STRIFE}
  d_items,
{$ENDIF}
  info_h,
  info,
  info_common,
  p_gender,
  DelphiDoom.Obituary.Types,
  DelphiDoom.Obituary.Genders,
  r_renderstyle,
  DelphiDoom.Palette.TranslationBlood,
  sounddata,
  sounds;

type
  /// <summary>The helpers of this unit, as static methods (issue #266)</summary>
  TTableExportNamesLocalRoutines = class sealed
  public
    class function ListToArray(const AList: TDTextList): TArray<string>; static;
  end;

class function TTableExportNamesLocalRoutines.ListToArray(const AList: TDTextList): TArray<string>;
var
  LIndex: Integer;
begin
  if not Assigned(AList) then
    Exit(nil);
  SetLength(Result, AList.Count);
  for LIndex := 0 to AList.Count - 1 do
    Result[LIndex] := AList.Strings[LIndex];
end;

{ TEngineExportNames }

function TEngineExportNames.Names(ASet: TExportFlagSet): TArray<string>;
begin
  case ASet of
    fsMobjFlags: Result := TTableExportNamesLocalRoutines.ListToArray(TDehMainRoutines.mobj_flags);
{$IFDEF HERETIC_OR_HEXEN}
    fsMobjFlags2: Result := TTableExportNamesLocalRoutines.ListToArray(TDehMainRoutines.mobj_flags2);
{$ENDIF}
    fsMobjFlagsEx: Result := TTableExportNamesLocalRoutines.ListToArray(TDehMainRoutines.mobj_flags_ex);
    fsMobjFlags2Ex: Result := TTableExportNamesLocalRoutines.ListToArray(TDehMainRoutines.mobj_flags2_ex);
    fsMobjFlags3Ex: Result := TTableExportNamesLocalRoutines.ListToArray(TDehMainRoutines.mobj_flags3_ex);
    fsMobjFlags4Ex: Result := TTableExportNamesLocalRoutines.ListToArray(TDehMainRoutines.mobj_flags4_ex);
    fsMobjFlags5Ex: Result := TTableExportNamesLocalRoutines.ListToArray(TDehMainRoutines.mobj_flags5_ex);
    fsMobjFlags6Ex: Result := TTableExportNamesLocalRoutines.ListToArray(TDehMainRoutines.mobj_flags6_ex);
    fsStateFlagsEx: Result := TTableExportNamesLocalRoutines.ListToArray(TDehMainRoutines.state_flags_ex);
    fsStateFlagsMbf21: Result := TTableExportNamesLocalRoutines.ListToArray(TDehMainRoutines.state_flags_mbf21);
    fsWeaponFlagsMbf21: Result := TTableExportNamesLocalRoutines.ListToArray(TDehMainRoutines.weapon_flags_mbf21);
  else
    Result := nil;
  end;
end;

function TEngineExportNames.Count(AKind: TExportEnum): Integer;
begin
  case AKind of
    eeState: Result := Ord(DO_NUMSTATES);
    eeSprite: Result := Ord(DO_NUMSPRITES);
    eeSound: Result := Ord(DO_NUMSFX);
    eeMusic: Result := Ord(DO_NUMMUSIC);
    eeMobj: Result := Ord(DO_NUMMOBJTYPES);
    eeGender: Result := Ord(NUMGENDERS);
    eeRenderStyle: Result := Ord(NUMMOBJRENDERSTYLES);
    eeWeapon: Result := Ord(NUMWEAPONS);
    eePlayerClass:
{$IFDEF HEXEN}
      Result := Ord(NUMCLASSES) + 1;
{$ELSE}
      Result := 0;
{$ENDIF}
    eeAmmo:
{$IFDEF HEXEN}
      Result := Ord(MANA_NONE) + 1;
{$ELSE}
      Result := Ord(NUMAMMO) + 2;
{$ENDIF}
  else
    Result := 0;
  end;
end;

function TEngineExportNames.Name(AKind: TExportEnum; AOrdinal: Integer): string;
begin
  case AKind of
    eeState: Result := GetENumName(TypeInfo(statenum_t), AOrdinal);
    eeSprite: Result := GetENumName(TypeInfo(spritenum_t), AOrdinal);
    eeSound: Result := GetENumName(TypeInfo(sfxenum_t), AOrdinal);
    eeMusic: Result := GetENumName(TypeInfo(musicenum_t), AOrdinal);
    eeMobj: Result := GetENumName(TypeInfo(mobjtype_t), AOrdinal);
    eeGender: Result := GetENumName(TypeInfo(gender_t), AOrdinal);
    eeRenderStyle: Result := GetENumName(TypeInfo(mobjrenderstyle_t), AOrdinal);
    eeWeapon: Result := GetENumName(TypeInfo(weapontype_t), AOrdinal);
    eePlayerClass:
{$IFDEF HEXEN}
      Result := GetENumName(TypeInfo(pclass_t), AOrdinal);
{$ELSE}
      Result := '';
{$ENDIF}
    eeAmmo:
{$IFDEF HEXEN}
      Result := GetENumName(TypeInfo(manatype_t), AOrdinal);
{$ELSE}
      Result := GetENumName(TypeInfo(ammotype_t), AOrdinal);
{$ENDIF}
  else
    Result := '';
  end;
end;

function TEngineExportNames.ThingName(AIndex: Integer): string;
begin
  Result := TInfoCommonRoutines.Info_GetMobjName(AIndex);
end;

function TEngineExportNames.SoundName(ASound: Integer): string;
begin
  Result := TSoundsRoutines.S_GetSoundNameForNum(ASound);
end;

function TEngineExportNames.BloodName(AColor: Integer): string;
begin
  Result := TTranslationBlood.NameOf(AColor);
end;

function TEngineExportNames.GroupName(AGroup: TExportGroup; AValue: Integer): string;
begin
  case AGroup of
    egInfighting: Result := TInfoCommonRoutines.Info_InfightingGroupToString(AValue);
    egProjectile: Result := TInfoCommonRoutines.Info_ProjectileGroupToString(AValue);
  else
    Result := TInfoCommonRoutines.Info_SplashGroupToString(AValue);
  end;
end;

function TEngineExportNames.RenderStyleToken(AValue: Integer): string;
begin
  Result := TDehMainRoutines.renderstyle_tokens[AValue];
end;

function TEngineExportNames.GenderToken(AValue: Integer): string;
begin
  Result := TObituaryGenders.NameOf(TObituaryGender(AValue));
end;

function TEngineExportNames.AmmoToken(AIndex: Integer): string;
begin
  Result := TDehMainRoutines.ammotype_tokens.Strings[AIndex];
end;

function TEngineExportNames.WeaponToken(AIndex: Integer): string;
begin
  Result := TDehMainRoutines.weapontype_tokens.Strings[AIndex];
end;

function TEngineExportNames.PlayerClassToken(AIndex: Integer): string;
begin
{$IFDEF HEXEN}
  Result := TDehMainRoutines.playerclass_tokens.Strings[AIndex];
{$ELSE}
  Result := '';
{$ENDIF}
end;

end.
