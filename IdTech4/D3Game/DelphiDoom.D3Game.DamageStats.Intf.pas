{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the counts of the damage (contract)       }
{                                                                              }
{  How many hits took health away, how much, how many entities were killed,   }
{  how many splash damages went off and how many entities they hurt: what the }
{  summary of Doom3 -headless prints. Written for the repository.              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.DamageStats.Intf;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>The counts of the damage of a game, from the start of the program</summary>
  ID3DamageStats = interface
    ['{8B4E1F27-3C90-4D6A-A51E-2F7B09C3D814}']
    /// <summary>idEntity::Damage (or a subclass) took that health away (a damage above zero)</summary>
    procedure NoteDamage(const AHealth: Integer);
    /// <summary>The damage killed the entity (its health went from above zero to zero or below)</summary>
    procedure NoteKilled;
    /// <summary>idGameLocal::RadiusDamage ran with a damage def that exists</summary>
    procedure NoteRadiusDamage;
    /// <summary>idGameLocal::RadiusDamage damaged an entity within the radius</summary>
    procedure NoteRadiusVictim;
    /// <summary>The hits that took health away</summary>
    function GetHits: Integer;
    /// <summary>The health taken away</summary>
    function GetHealth: Integer;
    /// <summary>The hits that killed an entity that was alive</summary>
    function GetKilled: Integer;
    /// <summary>The splash damages</summary>
    function GetRadiusDamages: Integer;
    /// <summary>The entities damaged by a splash damage</summary>
    function GetRadiusVictims: Integer;
  end;

implementation

end.
