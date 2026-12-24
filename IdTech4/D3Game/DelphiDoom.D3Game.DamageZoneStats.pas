{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the counts of the damage zones            }
{                                                                              }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.DamageZoneStats;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.HeadStats, DelphiDoom.D3Game.DamageZoneStats.Intf;

type
  /// <summary>
  ///   The counts of the damage and of the heads with those of the damage zones: the game holds it as ID3DamageStats
  ///   and a part finds the counts of the zones with Supports
  /// </summary>
  TD3DamageZoneStats = class(TD3HeadStats, ID3DamageZoneStats)
  strict private
    FZoneHits: Integer;
    FHeadHits: Integer;
    FDamageBefore: Integer;
    FDamageAfter: Integer;
  public
    /// <inheritdoc/>
    procedure NoteZoneDamage(const AGroup: AnsiString; const ABefore, AAfter: Integer);
    /// <inheritdoc/>
    function GetZoneHits: Integer;
    /// <inheritdoc/>
    function GetHeadHits: Integer;
    /// <inheritdoc/>
    function GetDamageBefore: Integer;
    /// <inheritdoc/>
    function GetDamageAfter: Integer;
  end;

implementation

const
  SHeadGroup = 'head';

procedure TD3DamageZoneStats.NoteZoneDamage(const AGroup: AnsiString; const ABefore, AAfter: Integer);
begin
  Inc(FZoneHits);
  if AGroup = SHeadGroup then
    Inc(FHeadHits);
  Inc(FDamageBefore, ABefore);
  Inc(FDamageAfter, AAfter);
end;

function TD3DamageZoneStats.GetZoneHits: Integer;
begin
  Result := FZoneHits;
end;

function TD3DamageZoneStats.GetHeadHits: Integer;
begin
  Result := FHeadHits;
end;

function TD3DamageZoneStats.GetDamageBefore: Integer;
begin
  Result := FDamageBefore;
end;

function TD3DamageZoneStats.GetDamageAfter: Integer;
begin
  Result := FDamageAfter;
end;

end.
