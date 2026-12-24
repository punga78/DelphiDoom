{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the counts of the damage zones (contract) }
{                                                                              }
{  The hits of the actors that fell on a joint of a damage zone, those on the  }
{  head and the damage before and after the scale of the zone: what the        }
{  summary of Doom3 -headless prints. Written for the repository.              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.DamageZoneStats.Intf;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>
  ///   The counts of the damage zones of the actors, from the start of the program; the object of the damage counts
  ///   gives it with Supports
  /// </summary>
  ID3DamageZoneStats = interface
    ['{5E2C9A41-7B08-4F36-9D1A-C4E83B6F2A90}']
    /// <summary>idActor::Damage hit a joint of the zone: the damage before and after GetDamageForLocation</summary>
    procedure NoteZoneDamage(const AGroup: AnsiString; const ABefore, AAfter: Integer);
    /// <summary>The hits on a joint of a zone</summary>
    function GetZoneHits: Integer;
    /// <summary>The hits on a joint of the zone <c>head</c></summary>
    function GetHeadHits: Integer;
    /// <summary>The damage of those hits before the scales of the zones</summary>
    function GetDamageBefore: Integer;
    /// <summary>The damage of those hits after the scales of the zones</summary>
    function GetDamageAfter: Integer;
  end;

implementation

end.
