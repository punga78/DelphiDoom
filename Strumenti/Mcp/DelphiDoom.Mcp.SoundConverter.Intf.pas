{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - sound files to and from DMX lumps                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.SoundConverter.Intf;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Mcp.Resource.Types;

type
  /// <summary>Converts sound files to the DMX lumps of the games and back; bad data are EMcpToolException</summary>
  IMcpSoundConverter = interface
    ['{A41D7E26-90C3-4B85-B2F7-1D6C38E05A94}']
    /// <summary>
    ///   The DMX lump of a sound file (WAV and the other formats of Framework\Audio\Formati\Sound):
    ///   the channels are mixed into one and the samples become 8 bit, at the rate of the file
    /// </summary>
    function ImportToDmx(const AFile: TBytes): TMcpImportedSound;
    /// <summary>The WAV file (16 bit, mono, at the rate of the lump) of a DMX lump</summary>
    function ExportToWav(const ALump: TBytes): TMcpExportedSound;
  end;

implementation

end.
