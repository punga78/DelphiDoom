{******************************************************************************}
{                                                                              }
{  DelphiDoom: greed library - the contracts of the saved games                 }
{  Port of xGreed (Jim Valavanis)                                               }
{                                                                              }
{  xGreed (Jim Valavanis) and Raven 3D engine (c) 1996 Softdisk Publishing:    }
{  the user declares this port GPL v2 or later; the right on the parts         }
{  derived from the Softdisk code is not verified (docs\LICENZE.md)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Greed.SaveFiles.Intf;

{$I DelphiDoom.Greed.inc}

interface

uses
  System.SysUtils, DelphiDoom.Greed.SaveTypes;

type
  /// <summary>The files of the saved games: whole files by name, in the folder of the game</summary>
  IGreedSaveFiles = interface
    /// <summary>Tells whether a save file exists.</summary>
    ['{6D18A4C3-E250-4B97-A1F6-3C8B05E9D274}']
    function Exists(const AName: string): Boolean;
    /// <summary>The whole file; EGreedNotFoundException if it is not there</summary>
    function ReadAll(const AName: string): TBytes;
    /// <summary>Creates or replaces the file; EGreedException if it cannot be written</summary>
    procedure WriteAll(const AName: string; const ABytes: TBytes);
  end;

implementation

end.
