{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the cvars of the game over the cvar       }
{  system                                                                      }
{                                                                              }
{  Port of Doom 3 (id Software): game\gamesys\SysCvar.cpp (the declarations    }
{  of g_skill, g_nightmare, g_cinematic, g_gravity, pm_stamina, g_debugScript, }
{  g_disasm)                                                                   }
{  and framework\Common.cpp (developer).                                       }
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
unit DelphiDoom.D3Game.CVars;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Console.CVar.Intf, DelphiDoom.Console.CVar.Variable, DelphiDoom.D3Game.Intf,
  DelphiDoom.D3Game.ScriptCVars.Intf, DelphiDoom.D3Game.SkillCVar.Intf, DelphiDoom.D3Game.NightmareCVar.Intf,
  DelphiDoom.D3Game.GravityCVar.Intf, DelphiDoom.D3Game.DormancyCVar.Intf, DelphiDoom.D3Game.StaminaCVar.Intf,
  DelphiDoom.D3Game.AirCVar.Intf;

type
  /// <summary>
  ///   The cvars the game reads and writes, registered in a cvar system (with the names, defaults and flags of the
  ///   original) and read from it at every call, so that a <c>set</c> of the console is seen. Whether the game is a
  ///   multiplayer one is not a cvar: it is given at creation.
  /// </summary>
  TD3GameCVars = class(TInterfacedObject, ID3GameSettings, ID3WorldCVars, ID3ScriptCVars, ID3SkillCVar,
    ID3NightmareCVar, ID3GravityCVar, ID3DormancyCVar, ID3StaminaCVar, ID3AirCVar)
  strict private
    // keeps the system, and with it the variables, alive
    FSystem: ICVarSystem;
    FIsMultiplayer: Boolean;
    FSkill: TCVar;
    FNightmare: TCVar;
    FCinematic: TCVar;
    FGravity: TCVar;
    FStamina: TCVar;
    FAir: TCVar;
    FDeveloper: TCVar;
    FDebugScript: TCVar;
    FDisassemble: TCVar;
    FDormancy: TCVar;
    function Declare(const AName, AValue: AnsiString; const AFlags: Integer; const ADescription: AnsiString): TCVar;
  public
    /// <summary>Registers the cvars; a variable that is already there keeps its value</summary>
    constructor Create(const ASystem: ICVarSystem; const AIsMultiplayer: Boolean = False);
    /// <summary>g_skill</summary>
    function GetSkill: Integer;
    /// <summary>gameLocal.isMultiplayer</summary>
    function GetIsMultiplayer: Boolean;
    /// <summary>g_cinematic</summary>
    function GetCinematicEnabled: Boolean;
    /// <summary>g_gravity</summary>
    procedure SetGravity(const AValue: Single);
    /// <summary>g_gravity</summary>
    function GetGravity: Single;
    /// <summary>pm_stamina</summary>
    procedure SetStamina(const AValue: Single);
    /// <summary>pm_stamina</summary>
    function GetStamina: Single;
    /// <summary>pm_air</summary>
    function GetAirTics: Integer;
    /// <summary>g_debugScript</summary>
    function GetDebugScript: Boolean;
    /// <summary>developer</summary>
    function GetDeveloper: Boolean;
    /// <summary>g_disasm</summary>
    function GetDisassemble: Boolean;
    /// <summary>g_dormancy (of this port)</summary>
    function GetDormancy: Boolean;
    /// <summary>g_skill</summary>
    procedure SetSkillValue(const ASkill: Integer);
    /// <summary>g_nightmare</summary>
    procedure SetNightmare(const AValue: Boolean);
  end;

implementation

uses
  DelphiDoom.Console.CVar.Types;

constructor TD3GameCVars.Create(const ASystem: ICVarSystem; const AIsMultiplayer: Boolean);
begin
  inherited Create;
  FSystem := ASystem;
  FIsMultiplayer := AIsMultiplayer;
  FSkill := Declare('g_skill', '1', CVAR_GAME or CVAR_INTEGER, '');
  FNightmare := Declare('g_nightmare', '0', CVAR_GAME or CVAR_ARCHIVE or CVAR_BOOL,
    'if nightmare mode is allowed');
  FCinematic := Declare('g_cinematic', '1', CVAR_GAME or CVAR_BOOL,
    'skips updating entities that aren''t marked ''cinematic'' ''1'' during cinematics');
  // DEFAULT_GRAVITY_STRING of Game_local.h
  FGravity := Declare('g_gravity', '1066', CVAR_GAME or CVAR_FLOAT, '');
  FStamina := Declare('pm_stamina', '24', CVAR_GAME or CVAR_NETWORKSYNC or CVAR_FLOAT,
    'length of time player can run');
  // the text is the one of the original: the value counts frames, not milliseconds
  FAir := Declare('pm_air', '1800', CVAR_GAME or CVAR_NETWORKSYNC or CVAR_INTEGER,
    'how long in milliseconds the player can go without air before he starts taking damage');
  FDeveloper := Declare('developer', '0', CVAR_BOOL or CVAR_SYSTEM or CVAR_NOCHEAT, 'developer mode');
  FDebugScript := Declare('g_debugScript', '0', CVAR_GAME or CVAR_BOOL, '');
  // not in the original, where the entities always can go dormant: 0 keeps them awake
  FDormancy := Declare('g_dormancy', '1', CVAR_GAME or CVAR_BOOL,
    'the entities cut off from the player go dormant');
  FDisassemble := Declare('g_disasm', '0', CVAR_GAME or CVAR_BOOL,
    'disassemble script into base/script/disasm.txt on the local drive when script is compiled');
end;

function TD3GameCVars.Declare(const AName, AValue: AnsiString; const AFlags: Integer;
  const ADescription: AnsiString): TCVar;
begin
  Result := FSystem.Register(TCVarDefinition.Create(AName, AValue, AFlags, ADescription));
end;

function TD3GameCVars.GetSkill: Integer;
begin
  Result := FSkill.GetInteger;
end;

function TD3GameCVars.GetIsMultiplayer: Boolean;
begin
  Result := FIsMultiplayer;
end;

function TD3GameCVars.GetCinematicEnabled: Boolean;
begin
  Result := FCinematic.GetBool;
end;

function TD3GameCVars.GetGravity: Single;
begin
  Result := FGravity.GetFloat;
end;

function TD3GameCVars.GetStamina: Single;
begin
  Result := FStamina.GetFloat;
end;

function TD3GameCVars.GetAirTics: Integer;
begin
  Result := FAir.GetInteger;
end;

procedure TD3GameCVars.SetGravity(const AValue: Single);
begin
  FGravity.SetFloat(AValue);
end;

procedure TD3GameCVars.SetStamina(const AValue: Single);
begin
  FStamina.SetFloat(AValue);
end;

function TD3GameCVars.GetDebugScript: Boolean;
begin
  Result := FDebugScript.GetBool;
end;

function TD3GameCVars.GetDeveloper: Boolean;
begin
  Result := FDeveloper.GetBool;
end;

function TD3GameCVars.GetDormancy: Boolean;
begin
  Result := FDormancy.GetBool;
end;

function TD3GameCVars.GetDisassemble: Boolean;
begin
  Result := FDisassemble.GetBool;
end;

procedure TD3GameCVars.SetSkillValue(const ASkill: Integer);
begin
  FSkill.SetInteger(ASkill);
end;

procedure TD3GameCVars.SetNightmare(const AValue: Boolean);
begin
  FNightmare.SetBool(AValue);
end;

end.
