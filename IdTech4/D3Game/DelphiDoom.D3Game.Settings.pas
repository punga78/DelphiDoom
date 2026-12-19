{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the cvars the game reads (fixed values)   }
{                                                                              }
{  Written for this repository (the original reads g_skill and the others      }
{  from the cvar system).                                                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.Settings;

interface

uses
  DelphiDoom.D3Game.Intf;

type
  /// <summary>
  ///   <c>ID3GameSettings</c> with the values given at creation: the skill (0 easy .. 3 nightmare), multiplayer and
  ///   <c>g_cinematic</c>. A program that has a cvar system gives its own adapter.
  /// </summary>
  TD3GameSettings = class(TInterfacedObject, ID3GameSettings)
  strict private
    FSkill: Integer;
    FIsMultiplayer: Boolean;
    FCinematicEnabled: Boolean;
  public
    /// <summary>
    /// Stores skill (default 1), multiplayer flag (default False) and cinematic flag (default True) returned by the getters.
    /// </summary>
    constructor Create(const ASkill: Integer = 1; const AIsMultiplayer: Boolean = False;
      const ACinematicEnabled: Boolean = True);
    /// <summary>Returns the skill level given at creation (0 easy to 3 nightmare).</summary>
    function GetSkill: Integer;
    /// <summary>Returns the multiplayer flag given at creation.</summary>
    function GetIsMultiplayer: Boolean;
    /// <summary>Returns whether cinematics are enabled (g_cinematic), as given at creation.</summary>
    function GetCinematicEnabled: Boolean;
  end;

implementation

constructor TD3GameSettings.Create(const ASkill: Integer; const AIsMultiplayer: Boolean;
  const ACinematicEnabled: Boolean);
begin
  inherited Create;
  FSkill := ASkill;
  FIsMultiplayer := AIsMultiplayer;
  FCinematicEnabled := ACinematicEnabled;
end;

function TD3GameSettings.GetSkill: Integer;
begin
  Result := FSkill;
end;

function TD3GameSettings.GetIsMultiplayer: Boolean;
begin
  Result := FIsMultiplayer;
end;

function TD3GameSettings.GetCinematicEnabled: Boolean;
begin
  Result := FCinematicEnabled;
end;

end.
