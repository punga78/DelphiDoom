{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the counts of the projectiles (contract)  }
{                                                                              }
{  How many projectiles were launched, exploded and fizzled: what the summary  }
{  of Doom3 -headless prints. Written for the repository.                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.ProjectileStats.Intf;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>The counts of the projectiles of a game, from the start of the program</summary>
  ID3ProjectileStats = interface
    ['{2E7C94B1-6A05-4F3D-9C28-B71D04E5A963}']
    /// <summary>idProjectile::Launch ended</summary>
    procedure NoteLaunched;
    /// <summary>idProjectile::Explode ran (not for a projectile already exploded or fizzled)</summary>
    procedure NoteExploded;
    /// <summary>idProjectile::Fizzle ran (not for a projectile already exploded or fizzled)</summary>
    procedure NoteFizzled;
    /// <summary>The projectiles launched</summary>
    function GetLaunched: Integer;
    /// <summary>The projectiles exploded</summary>
    function GetExploded: Integer;
    /// <summary>The projectiles fizzled</summary>
    function GetFizzled: Integer;
  end;

implementation

end.
