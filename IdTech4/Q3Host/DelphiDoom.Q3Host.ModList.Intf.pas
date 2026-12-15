{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the contract of the list of the mods   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.ModList.Intf;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>FS_GetModList: the "$modlist" of the file list of ui</summary>
  IQ3HostModList = interface
    ['{3F9A6C24-81D7-4E5B-B0C3-92E14A7D58F6}']
    /// <summary>
    ///   The list as FS_GetModList writes it in a buffer of ABufferSize bytes: for each mod its folder and its
    ///   description, each with its zero (nothing else, not even a zero when there is no mod); ACount is the number of
    ///   mods written
    /// </summary>
    function ModList(ABufferSize: Integer; out ACount: Integer): TBytes;
  end;

implementation

end.
