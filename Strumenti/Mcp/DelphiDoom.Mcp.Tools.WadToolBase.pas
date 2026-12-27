{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - base of the tools over the WAD library             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Tools.WadToolBase;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DelphiDoom.Wad.Types,
  DelphiDoom.Wad.Intf,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Tool.Intf,
  DelphiDoom.Mcp.Workspace.Intf,
  DelphiDoom.Mcp.WadLibrary.Intf;

type
  /// <summary>
  ///   What the WAD tools share: the workspace that checks the paths, the WAD library, and the
  ///   way a result becomes text. A tool gives its name, description, schema and Run
  /// </summary>
  TMcpWadToolBase = class abstract(TInterfacedObject, IMcpTool)
  strict private
    FWorkspace: IMcpWorkspace;
    FLibrary: IMcpWadLibrary;
  strict protected
    /// <summary>The result of the tool as a new JSON object, owned by the caller</summary>
    function Run(const AArguments: TJSONObject): TJSONObject; virtual; abstract;
    /// <summary>Opens the WAD of the argument "path" for reading; AFullPath is its checked path</summary>
    function OpenForRead(const AArguments: TJSONObject; out AFullPath: string): IWadSource;
    /// <summary>The name of a WAD kind as in the header: IWAD, PWAD, DWAD</summary>
    class function KindName(AKind: TWadKind): string; static;
    /// <summary>The workspace</summary>
    property Workspace: IMcpWorkspace read FWorkspace;
    /// <summary>The WAD library</summary>
    property WadLibrary: IMcpWadLibrary read FLibrary;
  public
    /// <summary>AWorkspace checks every path, ALibrary opens and makes the WADs</summary>
    constructor Create(const AWorkspace: IMcpWorkspace; const ALibrary: IMcpWadLibrary);
    /// <summary>Name of the tool</summary>
    function GetName: string; virtual; abstract;
    /// <summary>Description of the tool</summary>
    function GetDescription: string; virtual; abstract;
    /// <summary>JSON Schema of the arguments</summary>
    function GetInputSchema: string; virtual; abstract;
    /// <summary>Runs the tool and gives its result as compact JSON</summary>
    function Execute(const AArguments: TJSONObject): string;
  end;

implementation

uses
  DelphiDoom.Mcp.Arguments;

const
  ARGUMENT_PATH = 'path';

resourcestring
  SNoDependency = 'A WAD tool needs a workspace and a WAD library';

{ TMcpWadToolBase }

constructor TMcpWadToolBase.Create(const AWorkspace: IMcpWorkspace; const ALibrary: IMcpWadLibrary);
begin
  inherited Create;
  if not Assigned(AWorkspace) or not Assigned(ALibrary) then
    raise EMcpException.Create(SNoDependency);
  FWorkspace := AWorkspace;
  FLibrary := ALibrary;
end;

function TMcpWadToolBase.OpenForRead(const AArguments: TJSONObject; out AFullPath: string): IWadSource;
begin
  AFullPath := FWorkspace.ResolveForRead(TMcpArguments.RequireString(AArguments, ARGUMENT_PATH));
  Result := FLibrary.Open(AFullPath);
end;

class function TMcpWadToolBase.KindName(AKind: TWadKind): string;
begin
  case AKind of
    TWadKind.IWad:
      Result := 'IWAD';
    TWadKind.DWad:
      Result := 'DWAD';
  else
    Result := 'PWAD';
  end;
end;

function TMcpWadToolBase.Execute(const AArguments: TJSONObject): string;
var
  LResult: TJSONObject;
begin
  LResult := Run(AArguments);
  try
    Result := LResult.ToJSON;
  finally
    LResult.Free;
  end;
end;

end.
