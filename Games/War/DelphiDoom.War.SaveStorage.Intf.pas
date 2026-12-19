{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - the contracts of the program Warcraft32           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.SaveStorage.Intf;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>Where the saved game of the quick slot is kept (a file next to the program, or the memory of a test)</summary>
  IWarSaveStorage = interface
    /// <summary>Writes the saved game bytes to the storage.</summary>
    ['{91D0E6A4-5B73-4F28-A6C1-2E8F40D7B359}']
    procedure Write(const ABytes: TBytes);
    /// <summary>False when the slot is empty</summary>
    function TryRead(out ABytes: TBytes): Boolean;
  end;

implementation

end.
