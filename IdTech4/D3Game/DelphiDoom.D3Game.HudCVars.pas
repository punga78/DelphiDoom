{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the cvars of the hud of the player        }
{                                                                              }
{  Port of Doom 3 (id Software): the declarations of g_showHud and             }
{  g_showProjectilePct of game\gamesys\SysCvar.cpp, and the                    }
{  cvarSystem->GetCVarInteger( "s_showLevelMeter" ) of idPlayer::DrawHUD.      }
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
unit DelphiDoom.D3Game.HudCVars;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Console.CVar.Intf, DelphiDoom.D3Game.HudCVars.Intf;

type
  /// <summary>
  ///   The cvars of the hud in the cvar system, read at every request (a <c>set</c> of the console is seen at once)
  /// </summary>
  TD3HudCVars = class(TInterfacedObject, ID3HudCVars)
  strict private
    FSystem: ICVarSystem;
  public
    /// <summary>Registers g_showHud and g_showProjectilePct (a variable that is already there keeps its value)</summary>
    constructor Create(const ASystem: ICVarSystem);
    /// <inheritdoc/>
    function GetShowHud: Boolean;
    /// <inheritdoc/>
    function GetShowProjectilePct: Integer;
    /// <inheritdoc/>
    function GetShowLevelMeter: Integer;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Console.CVar.Types, DelphiDoom.Console.CVar.Variable;

const
  SShowHud = 'g_showHud';
  SShowProjectilePct = 'g_showProjectilePct';
  SShowLevelMeter = 's_showLevelMeter';

constructor TD3HudCVars.Create(const ASystem: ICVarSystem);
begin
  inherited Create;
  if not Assigned(ASystem) then
    raise EArgumentNilException.Create('ASystem');
  FSystem := ASystem;
  FSystem.Register(TCVarDefinition.Create(SShowHud, '1', CVAR_GAME or CVAR_ARCHIVE or CVAR_BOOL, ''));
  FSystem.Register(TCVarDefinition.Create(SShowProjectilePct, '0', CVAR_GAME or CVAR_ARCHIVE or CVAR_BOOL,
    'enables display of player hit percentage'));
end;

function TD3HudCVars.GetShowHud: Boolean;
begin
  Result := FSystem.Find(SShowHud).GetBool;
end;

function TD3HudCVars.GetShowProjectilePct: Integer;
begin
  Result := FSystem.Find(SShowProjectilePct).GetInteger;
end;

function TD3HudCVars.GetShowLevelMeter: Integer;
var
  LVariable: TCVar;
begin
  // idCVarSystemLocal::GetCVarInteger gives 0 for a cvar that is not there
  LVariable := FSystem.Find(SShowLevelMeter);
  if Assigned(LVariable) then
    Result := LVariable.GetInteger
  else
    Result := 0;
end;

end.
