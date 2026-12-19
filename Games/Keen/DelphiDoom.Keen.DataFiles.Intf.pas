{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.DataFiles.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>Where the files of the game are: a folder, or the memory of a test</summary>
  IKeenDataFiles = interface
    /// <summary>Tells whether a data file with the given name exists.</summary>
    ['{2F6B91D8-40C3-4A75-9E0D-83B5C6A1E274}']
    function Exists(const AName: string): Boolean;
    /// <summary>A new stream on the file, that the caller owns; EKeenFileNotFoundException if it is not there</summary>
    function OpenStream(const AName: string): TStream;
    /// <summary>The whole file; EKeenFileNotFoundException if it is not there</summary>
    function ReadAll(const AName: string): TBytes;
  end;

implementation

end.
