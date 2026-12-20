{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the cvars of the damage of the player     }
{                                                                              }
{  Port of Doom 3 (id Software): the declarations of g_knockback,              }
{  g_damageScale, g_armorProtection and g_useDynamicProtection of              }
{  game\gamesys\SysCvar.cpp (the cvars that idPlayer::Damage reads and the     }
{  dynamic protection writes).                                                 }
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
unit DelphiDoom.D3Game.PlayerDamageCVars;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Console.CVar.Intf, DelphiDoom.D3Game.PlayerDamageCVars.Intf;

type
  /// <summary>
  ///   The cvars of the damage of the player in the cvar system, read at every request (a <c>set</c> of the console
  ///   is seen at once)
  /// </summary>
  TD3PlayerDamageCVars = class(TInterfacedObject, ID3PlayerDamageCVars)
  strict private
    FSystem: ICVarSystem;
    function GetFloat(const AName: AnsiString): Single;
  public
    /// <summary>Registers the four cvars (a variable that is already there keeps its value)</summary>
    constructor Create(const ASystem: ICVarSystem);
    /// <inheritdoc/>
    function GetArmorProtection: Single;
    /// <inheritdoc/>
    procedure SetArmorProtection(const AValue: Single);
    /// <inheritdoc/>
    function GetKnockback: Single;
    /// <inheritdoc/>
    function GetDamageScale: Single;
    /// <inheritdoc/>
    procedure SetDamageScale(const AValue: Single);
    /// <inheritdoc/>
    function GetUseDynamicProtection: Boolean;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Console.CVar.Types, DelphiDoom.Console.CVar.Variable;

const
  SKnockback = 'g_knockback';
  SDamageScale = 'g_damageScale';
  SArmorProtection = 'g_armorProtection';
  SUseDynamicProtection = 'g_useDynamicProtection';

constructor TD3PlayerDamageCVars.Create(const ASystem: ICVarSystem);
begin
  inherited Create;
  if not Assigned(ASystem) then
    raise EArgumentNilException.Create('ASystem');
  FSystem := ASystem;
  FSystem.Register(TCVarDefinition.Create(SKnockback, '1000', CVAR_GAME or CVAR_INTEGER, ''));
  FSystem.Register(TCVarDefinition.Create(SDamageScale, '1', CVAR_GAME or CVAR_FLOAT or CVAR_ARCHIVE,
    'scale final damage on player by this factor'));
  FSystem.Register(TCVarDefinition.Create(SArmorProtection, '0.3', CVAR_GAME or CVAR_FLOAT or CVAR_ARCHIVE,
    'armor takes this percentage of damage'));
  FSystem.Register(TCVarDefinition.Create(SUseDynamicProtection, '1', CVAR_GAME or CVAR_BOOL or CVAR_ARCHIVE,
    'scale damage and armor dynamically to keep the player alive more often'));
end;

function TD3PlayerDamageCVars.GetFloat(const AName: AnsiString): Single;
begin
  Result := FSystem.Find(AName).GetFloat;
end;

function TD3PlayerDamageCVars.GetArmorProtection: Single;
begin
  Result := GetFloat(SArmorProtection);
end;

procedure TD3PlayerDamageCVars.SetArmorProtection(const AValue: Single);
begin
  FSystem.Find(SArmorProtection).SetFloat(AValue);
end;

function TD3PlayerDamageCVars.GetKnockback: Single;
begin
  Result := GetFloat(SKnockback);
end;

function TD3PlayerDamageCVars.GetDamageScale: Single;
begin
  Result := GetFloat(SDamageScale);
end;

procedure TD3PlayerDamageCVars.SetDamageScale(const AValue: Single);
begin
  FSystem.Find(SDamageScale).SetFloat(AValue);
end;

function TD3PlayerDamageCVars.GetUseDynamicProtection: Boolean;
begin
  Result := FSystem.Find(SUseDynamicProtection).GetBool;
end;

end.
