{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts of the user interface and of the    }
{  game around the levels                                                       }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.UserIntf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.UserTypes, DelphiDoom.Keen.Intf, DelphiDoom.Keen.Video.Intf, DelphiDoom.Keen.WorkingMap.Intf;

type
  /// <summary>The files that the game writes next to itself: the configuration and the saved games</summary>
  IKeenUserFiles = interface
    ['{2D6F1A93-C875-4B40-8E12-A9B3D047F65C}']
    /// <summary>False if the file is not there or cannot be read</summary>
    function TryRead(const AName: string; out ABytes: TBytes): Boolean;
    /// <summary>False if the file cannot be written</summary>
    function TryWrite(const AName: string; const ABytes: TBytes): Boolean;
    /// <summary>Deletes the named file.</summary>
    procedure Delete(const AName: string);
  end;

implementation

end.
