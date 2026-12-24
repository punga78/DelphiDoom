{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - where servercache.dat lives            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.ServerCache.Intf;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>The file of the server lists of the menus (FS_SV_FOpenFileRead and Write of "servercache.dat")</summary>
  IQ3ServerCacheStore = interface
    ['{7A2C9E15-64B8-4D3F-9C41-E05D8B1A6F27}']
    /// <summary>The bytes of the file; False when there is none</summary>
    function TryRead(out AData: TBytes): Boolean;
    /// <summary>A file that cannot be written is said, not raised: the lists are only a cache</summary>
    procedure Write(const AData: TBytes);
  end;

implementation

end.
