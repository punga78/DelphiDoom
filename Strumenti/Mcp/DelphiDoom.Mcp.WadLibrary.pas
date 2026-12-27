{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - the WAD library in the same process                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.WadLibrary;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Wad.Types,
  DelphiDoom.Wad.Intf,
  DelphiDoom.Mcp.WadLibrary.Intf;

type
  /// <summary>IMcpWadLibrary over TWadFactory of Framework\Formati\Wad</summary>
  TMcpWadLibrary = class(TInterfacedObject, IMcpWadLibrary)
  public
    /// <summary>TWadFactory.OpenPath</summary>
    function Open(const AFullPath: string): IWadSource;
    /// <summary>TWadFactory.OpenBytes</summary>
    function OpenBytes(const AName: string; const ABytes: TBytes): IWadSource;
    /// <summary>TWadFactory.CreateBuilder</summary>
    function CreateBuilder(AKind: TWadKind): IWadBuilder;
  end;

implementation

uses
  DelphiDoom.Wad.Factory;

{ TMcpWadLibrary }

function TMcpWadLibrary.Open(const AFullPath: string): IWadSource;
begin
  Result := TWadFactory.OpenPath(AFullPath);
end;

function TMcpWadLibrary.OpenBytes(const AName: string; const ABytes: TBytes): IWadSource;
begin
  Result := TWadFactory.OpenBytes(AName, ABytes);
end;

function TMcpWadLibrary.CreateBuilder(AKind: TWadKind): IWadBuilder;
begin
  Result := TWadFactory.CreateBuilder(AKind);
end;

end.
