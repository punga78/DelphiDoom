{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the counts of the damage                  }
{                                                                              }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.DamageStats;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.DamageStats.Intf;

type
  /// <summary>Five counters, starting at zero</summary>
  TD3DamageStats = class(TInterfacedObject, ID3DamageStats)
  strict private
    FHits: Integer;
    FHealth: Integer;
    FKilled: Integer;
    FRadiusDamages: Integer;
    FRadiusVictims: Integer;
  public
    /// <inheritdoc/>
    procedure NoteDamage(const AHealth: Integer);
    /// <inheritdoc/>
    procedure NoteKilled;
    /// <inheritdoc/>
    procedure NoteRadiusDamage;
    /// <inheritdoc/>
    procedure NoteRadiusVictim;
    /// <inheritdoc/>
    function GetHits: Integer;
    /// <inheritdoc/>
    function GetHealth: Integer;
    /// <inheritdoc/>
    function GetKilled: Integer;
    /// <inheritdoc/>
    function GetRadiusDamages: Integer;
    /// <inheritdoc/>
    function GetRadiusVictims: Integer;
  end;

implementation

procedure TD3DamageStats.NoteDamage(const AHealth: Integer);
begin
  Inc(FHits);
  Inc(FHealth, AHealth);
end;

procedure TD3DamageStats.NoteKilled;
begin
  Inc(FKilled);
end;

procedure TD3DamageStats.NoteRadiusDamage;
begin
  Inc(FRadiusDamages);
end;

procedure TD3DamageStats.NoteRadiusVictim;
begin
  Inc(FRadiusVictims);
end;

function TD3DamageStats.GetHits: Integer;
begin
  Result := FHits;
end;

function TD3DamageStats.GetHealth: Integer;
begin
  Result := FHealth;
end;

function TD3DamageStats.GetKilled: Integer;
begin
  Result := FKilled;
end;

function TD3DamageStats.GetRadiusDamages: Integer;
begin
  Result := FRadiusDamages;
end;

function TD3DamageStats.GetRadiusVictims: Integer;
begin
  Result := FRadiusVictims;
end;

end.
