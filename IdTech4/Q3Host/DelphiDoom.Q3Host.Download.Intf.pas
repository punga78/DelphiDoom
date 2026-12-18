{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - contracts of the download of paks      }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): files.c         }
{  (FS_SV_FOpenFileRead, FS_SV_FOpenFileWrite, FS_SV_Rename, FS_SV_FileExists),}
{  cl_main.c (CL_InitDownloads) and cl_parse.c (CL_ParseDownload). Copyright   }
{  (C) 1999-2005 Id Software, Inc. (HTTP: CL_cURL_PerformDownload of          }
{  ioquake3, from its texts.) This unit is derived from the Quake III          }
{  Arena source code and is therefore available under the GNU General Public   }
{  License, version 2 or (at your option) any later version.                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.Download.Intf;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, System.Classes;

type
  /// <summary>
  ///   The files of a download as the FS_SV_* functions of the C see them: names are relative to fs_homepath and
  ///   already hold the game folder ("baseoa/pak7.pk3"), unlike the files the game writes
  /// </summary>
  IQ3DownloadFiles = interface
    ['{4E7B1C25-93A0-4D68-B2F1-5A06C8D93E17}']
    /// <summary>
    ///   FS_SV_FOpenFileRead: a new stream to read the file below fs_homepath, then fs_basepath; nil when it is not
    ///   there. ASize is its length (0 when nil). The stream belongs to the caller
    /// </summary>
    function OpenRead(const AName: string; out ASize: Int64): TStream;
    /// <summary>
    ///   FS_SV_FOpenFileWrite of "AName.tmp" below fs_homepath, the folders created; nil when it cannot be opened. The
    ///   stream belongs to the caller
    /// </summary>
    function CreateTemporary(const ALocalName: string): TStream;
    /// <summary>The OS path of "ALocalName.tmp" (what a loader of paks opens to look at the file)</summary>
    function TemporaryPath(const ALocalName: string): string;
    /// <summary>FS_SV_FileExists: the file is below fs_homepath</summary>
    function Exists(const ALocalName: string): Boolean;
    /// <summary>FS_SV_Rename: "ALocalName.tmp" becomes ALocalName; False when it cannot be done</summary>
    function Commit(const ALocalName: string): Boolean;
    /// <summary>The temporary file is removed (a download that failed); nothing when it is not there</summary>
    procedure Discard(const ALocalName: string);
  end;

  /// <summary>What the parser of the server messages tells a download: a block of the file (svc_download)</summary>
  // stile-ok: S05 le due interfacce del client sono un'unica cosa (il parser vede solo la piu' piccola)
  IQ3ClientDownloadBlocks = interface
    ['{B9D2F683-1A57-4E04-8C3B-70E5A1D4F926}']
    /// <summary>
    ///   CL_ParseDownload after the message is read: ABlock is the number of the block, ATotalSize the size of the whole
    ///   file in block 0 (0 in the others), AData the bytes (empty: the end of the file)
    /// </summary>
    procedure Block(ABlock, ATotalSize: Integer; const AData: TBytes);
  end;

  /// <summary>
  ///   The downloads of a client: after a gamestate it looks for the paks the server referenced that it lacks and asks
  ///   for them one by one
  /// </summary>
  IQ3ClientDownloads = interface(IQ3ClientDownloadBlocks)
    ['{2D84A7E1-5C39-4B0F-96A8-E31F70B5C482}']
    /// <summary>
    ///   CL_InitDownloads, called when a gamestate has been read: True when a download was started (the client must
    ///   not load anything until the server sends the gamestate again); False when there is nothing to download
    /// </summary>
    function Start: Boolean;
    /// <summary>A download runs, or the client waits for the gamestate that "donedl" asks for</summary>
    function IsActive: Boolean;
    /// <summary>A download failed (refused, damaged, a file that cannot be written): the client has to leave the server</summary>
    function HasFailed: Boolean;
    /// <summary>The server refused the file (svc_download with a negative size): AServerText is the text it gave</summary>
    procedure Refused(const AServerText: string);
    /// <summary>CL_Disconnect: the file that was coming is dropped</summary>
    procedure Cancel;
    /// <summary>
    ///   CL_cURL_PerformDownload, once a frame of the client: the bytes of a file fetched over HTTP are written and, at
    ///   its end, the file is checked and the next one asked for. Nothing when no file comes over HTTP
    /// </summary>
    procedure Frame;
  end;

implementation

end.
