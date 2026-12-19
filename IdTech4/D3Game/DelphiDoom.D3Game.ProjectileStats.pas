{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the counts of the projectiles            }
{                                                                              }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.ProjectileStats;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ProjectileStats.Intf;

type
  /// <summary>Three counters, starting at zero</summary>
  TD3ProjectileStats = class(TInterfacedObject, ID3ProjectileStats)
  strict private
    FLaunched: Integer;
    FExploded: Integer;
    FFizzled: Integer;
  public
    /// <inheritdoc/>
    procedure NoteLaunched;
    /// <inheritdoc/>
    procedure NoteExploded;
    /// <inheritdoc/>
    procedure NoteFizzled;
    /// <inheritdoc/>
    function GetLaunched: Integer;
    /// <inheritdoc/>
    function GetExploded: Integer;
    /// <inheritdoc/>
    function GetFizzled: Integer;
  end;

implementation

procedure TD3ProjectileStats.NoteLaunched;
begin
  Inc(FLaunched);
end;

procedure TD3ProjectileStats.NoteExploded;
begin
  Inc(FExploded);
end;

procedure TD3ProjectileStats.NoteFizzled;
begin
  Inc(FFizzled);
end;

function TD3ProjectileStats.GetLaunched: Integer;
begin
  Result := FLaunched;
end;

function TD3ProjectileStats.GetExploded: Integer;
begin
  Result := FExploded;
end;

function TD3ProjectileStats.GetFizzled: Integer;
begin
  Result := FFizzled;
end;

end.
