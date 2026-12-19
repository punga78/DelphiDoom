{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - the animations of the game: contracts             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later            }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.CinematicCatalog.Intf;

{$I DelphiDoom.War.inc}

interface

uses
  DelphiDoom.Cinematic.Flic.Scene.Intf, DelphiDoom.War.Level.Types, DelphiDoom.War.Cinematic.Types;

type
  /// <summary>The animations of the game: names, loops and sounds (cinematics.txt of the remake)</summary>
  IWarCinematicCatalog = interface
    /// <summary>Returns the number of cinematics.</summary>
    ['{8A2D5F61-C3E7-4B09-9D14-6F0B7E3A5C82}']
    function Count: Integer;
    /// <summary>Returns the cinematic at the given index.</summary>
    function Item(AIndex: Integer): TWarCinematicEntry;
    /// <summary>The animation called AName (not case sensitive); False if the game has none</summary>
    function TryFind(const AName: string; out AEntry: TWarCinematicEntry): Boolean;
  end;

implementation

end.
