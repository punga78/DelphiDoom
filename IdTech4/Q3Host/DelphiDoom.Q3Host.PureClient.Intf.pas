{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the contract of a pure client          }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): files.c         }
{  (FS_PureServerSetLoadedPaks, FS_PureServerSetReferencedPaks) and            }
{  cl_parse.c (CL_SystemInfoChanged). Copyright (C) 1999-2005 Id Software,     }
{  Inc. This unit is derived from the Quake III Arena source code and is       }
{  therefore available under the GNU General Public License, version 2 or      }
{  (at your option) any later version.                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.PureClient.Intf;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>
  ///   What a client keeps of the pure server it is connected to: the checksums of the paks it may read from (the
  ///   search list is limited to them) and the paks the server referenced (the ones a client would have to download)
  /// </summary>
  IQ3PureClient = interface
    ['{6E1B9D34-2A57-4C80-93F6-B4D8105A7E2C}']
    /// <summary>
    ///   CL_SystemInfoChanged, the part about the paks: reads sv_paks, sv_pakNames, sv_referencedPaks,
    ///   sv_referencedPakNames and sv_pure from the systeminfo of a gamestate
    /// </summary>
    procedure SystemInfoChanged(const ASystemInfo: AnsiString);
    /// <summary>
    ///   FS_PureServerSetLoadedPaks: only the paks with one of the checksums (separated by spaces) are searched, and no
    ///   folder but for the files that are no data. An empty list allows everything again
    /// </summary>
    procedure SetLoadedPaks(const AChecksums, ANames: AnsiString);
    /// <summary>FS_PureServerSetReferencedPaks: the paks of the server that the client would have to download</summary>
    procedure SetReferencedPaks(const AChecksums, ANames: AnsiString);
    /// <summary>
    ///   What FS_Startup does after a FS_Restart (a new checksum feed): the paks of the server go first in the search
    ///   list, in its order (FS_ReorderPurePaks)
    /// </summary>
    procedure FileSystemRestarted;
    /// <summary>CL_Disconnect: cl_connectedToPureServer is false (the search list stays limited, as in the C)</summary>
    procedure Disconnected;
    /// <summary>cl_connectedToPureServer: the last systeminfo had sv_pure not 0</summary>
    function ConnectedToPureServer: Boolean;
    /// <summary>fs_serverPaks: the checksums the search list is limited to (empty: not limited)</summary>
    function ServerChecksums: TArray<Integer>;
    /// <summary>fs_serverPakNames</summary>
    function ServerNames: TArray<string>;
    /// <summary>fs_serverReferencedPaks</summary>
    function ReferencedChecksums: TArray<Integer>;
    /// <summary>fs_serverReferencedPakNames</summary>
    function ReferencedNames: TArray<string>;
  end;

implementation

end.
