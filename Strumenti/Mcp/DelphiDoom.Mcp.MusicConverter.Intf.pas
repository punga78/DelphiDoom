{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - music files to music lumps                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.MusicConverter.Intf;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Mcp.Resource.Types;

type
  /// <summary>Converts music files to the lumps the games play; bad data are EMcpToolException</summary>
  IMcpMusicConverter = interface
    ['{E9C35A18-6D24-4F07-8B91-52A7D0C3F6E4}']
    /// <summary>The format of the bytes (MUS, MIDI, XMI/CMF/SOP), Unknown when it is none of them</summary>
    function Detect(const AFile: TBytes): TMcpMusicFormat;
    /// <summary>
    ///   The lump in ATarget (Mus or Midi): a MUS stays as it is, a MIDI becomes MUS when asked,
    ///   an XMI, CMF or SOP becomes MIDI (song ATrack) and then MUS when asked. A MUS cannot become MIDI
    /// </summary>
    function Convert(const AFile: TBytes; ATarget: TMcpMusicFormat; ATrack: Integer): TMcpImportedMusic;
  end;

implementation

end.
