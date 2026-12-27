{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - what the tools need of the WAD library             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.WadLibrary.Intf;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Wad.Types,
  DelphiDoom.Wad.Intf;

type
  /// <summary>
  ///   Opens and makes WADs for the tools. In the first slice it is the library in the same
  ///   process (TWadFactory); DDWad.dll (TWadDllClient) gives the same interfaces
  /// </summary>
  IMcpWadLibrary = interface
    ['{4D9B0E36-7A15-4C2F-8E61-B3F7A02C5D48}']
    /// <summary>Opens a WAD, PAK, ZIP or folder from a full path already checked</summary>
    function Open(const AFullPath: string): IWadSource;
    /// <summary>Opens a WAD held in memory (the output of the node builder); AName names it in messages</summary>
    function OpenBytes(const AName: string; const ABytes: TBytes): IWadSource;
    /// <summary>A new empty builder that writes a WAD of that kind</summary>
    function CreateBuilder(AKind: TWadKind): IWadBuilder;
  end;

implementation

end.
