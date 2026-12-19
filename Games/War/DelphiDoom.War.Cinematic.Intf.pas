{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - the animations of the game: contracts             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later            }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Cinematic.Intf;

{$I DelphiDoom.War.inc}

interface

uses
  DelphiDoom.Cinematic.Flic.Scene.Intf, DelphiDoom.War.Level.Types, DelphiDoom.War.Cinematic.Types;

type
  /// <summary>Opens the animations of the game as scenes that a viewer can skip, with their sound</summary>
  IWarCinematicDirector = interface
    ['{D4B71E92-0A58-4C36-8F2B-3E95C1A7D640}']
    /// <summary>
    ///   The scene of the animation AName for a player of APlayerRace; nil if the game has no such animation or
    ///   its file is not there (HMAP01-12, OMAP01-12, LOSE1 and WIN1 are not on the disk of the DOS game we have):
    ///   the caller goes on to the next scene
    /// </summary>
    function TryOpen(const AName: string; APlayerRace: TWarRace): IFlicScene;
  end;

implementation

end.
