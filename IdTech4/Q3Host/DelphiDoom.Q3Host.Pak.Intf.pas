{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the contract of the pure paks          }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): files.c         }
{  (FS_LoadedPak*, FS_ReferencedPak*, FS_FileIsInPAK, FS_ClearPakReferences).  }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.Pak.Intf;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Wad.Fs.Intf;

const
  /// <summary>FS_GENERAL_REF: a file that is not a shader, a script or a menu was read from the pak</summary>
  Q3_PAK_GENERAL_REF = $01;
  /// <summary>FS_UI_REF: the pak holds the ui.qvm that was read</summary>
  Q3_PAK_UI_REF = $02;
  /// <summary>FS_CGAME_REF: the pak holds the cgame.qvm that was read</summary>
  Q3_PAK_CGAME_REF = $04;
  /// <summary>FS_QAGAME_REF: the pak holds the qagame.qvm that was read</summary>
  Q3_PAK_QAGAME_REF = $08;

type
  /// <summary>
  ///   What the pure server of Quake III asks of the paks: the checksums of the paks that are loaded and of the ones
  ///   a program read from (the references), with the feed of the server mixed in. The checksum feed is the
  ///   <c>fs_checksumFeed</c> of the file system: a new one forgets the references (FS_Restart)
  /// </summary>
  IQ3PakChecksums = interface
    ['{8C2E4A19-5D07-4B63-A1F8-3E90D6B7C245}']
    /// <summary>fs_checksumFeed; with a value that is not the one it has, every reference is forgotten (FS_Restart)</summary>
    procedure SetChecksumFeed(AFeed: Integer);
    /// <summary>fs_checksumFeed</summary>
    function GetChecksumFeed: Integer;
    /// <summary>FS_ClearPakReferences: the flags to forget; 0 forgets them all</summary>
    procedure ClearReferences(AFlags: Integer);
    /// <summary>
    ///   What FS_FOpenFileRead does when a file is found: a pak is marked as referenced (APack not nil); a file of a
    ///   folder that is not a configuration file sets the fake checksum that no server knows (fs_fakeChkSum)
    /// </summary>
    procedure NoteFileRead(const AName: AnsiString; const APack: IGamePack);
    /// <summary>
    ///   Reads nothing: marks as referenced the first pak of the search list that holds the file, as opening it would
    ///   (the client without a screen has no cgame and no ui that read their qvm). False when no pak has it
    /// </summary>
    function Touch(const AName: AnsiString): Boolean;
    /// <summary>FS_LoadedPakChecksums: the checksum of every pak, each followed by a space</summary>
    function LoadedChecksums: AnsiString;
    /// <summary>FS_LoadedPakNames: the names of the paks without ".pk3", separated by a space</summary>
    function LoadedNames: AnsiString;
    /// <summary>FS_LoadedPakPureChecksums: the checksum of every pak with the feed, each followed by a space</summary>
    function LoadedPureChecksums: AnsiString;
    /// <summary>FS_ReferencedPakChecksums</summary>
    function ReferencedChecksums: AnsiString;
    /// <summary>FS_ReferencedPakNames</summary>
    function ReferencedNames: AnsiString;
    /// <summary>FS_ReferencedPakPureChecksums: "cgame ui @ general ... encoded number", each followed by a space</summary>
    function ReferencedPureChecksums: AnsiString;
    /// <summary>
    ///   FS_FileIsInPAK: the first pak of the search list that holds the file gives its checksum with the feed;
    ///   False (the C answers -1) when there is none
    /// </summary>
    function FileIsInPak(const AName: AnsiString; out APureChecksum: Integer): Boolean;
    /// <summary>fs_checksumFeed</summary>
    property ChecksumFeed: Integer read GetChecksumFeed write SetChecksumFeed;
  end;

implementation

end.
