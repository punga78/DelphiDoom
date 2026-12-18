{******************************************************************************}
{                                                                              }
{  DelphiDoom: WAD library - IPakPathResolver                                  }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Wad.PakPathResolver.Intf;

{$I DelphiDoom.Wad.inc}

interface

uses
  DelphiDoom.Wad.Pak.Types;

type
  /// <summary>
  ///   The rules of TPakStream to open a name: a file on disk wins over the PAK file system,
  ///   then the mode, then the folder given apart
  /// </summary>
  IPakPathResolver = interface
    ['{2E86F4A9-5D17-4B60-A3C8-90F2B6D17E45}']
    /// <summary>
    ///   Tries the disk and the entries of the index in the order of the old code: ADisk opens a
    ///   path on disk, AEntry an entry of the index. True when one of them answered True
    /// </summary>
    function Resolve(const AName: string; AMode: TPakLookupMode; const APreferred: TArray<string>;
      const ADirectory: string; const ADisk: TPakDiskOpener; const AEntry: TPakEntryOpener): Boolean;
  end;

implementation

end.
