{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - list of the tools                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.ToolRegistry;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Tool.Intf,
  DelphiDoom.Mcp.ToolRegistry.Intf;

type
  /// <summary>The tools of the server in the order they were added</summary>
  TMcpToolRegistry = class(TInterfacedObject, IMcpToolRegistry)
  strict private
    FTools: TList<IMcpTool>;
  public
    /// <summary>Creates an empty list</summary>
    constructor Create;
    /// <summary>Releases the tools</summary>
    destructor Destroy; override;
    /// <summary>Getter of Count</summary>
    function GetCount: Integer;
    /// <summary>Getter of Tools</summary>
    function GetTool(AIndex: Integer): IMcpTool;
    /// <summary>Adds a tool with a name not used yet</summary>
    procedure Add(const ATool: IMcpTool);
    /// <summary>The tool with that name, nil when there is none</summary>
    function Find(const AName: string): IMcpTool;
  end;

implementation

resourcestring
  SNoTool = 'The tool to add is nil';
  SDuplicateTool = 'A tool named "%s" is already registered';
  SToolIndex = 'Tool index %d out of range';

{ TMcpToolRegistry }

constructor TMcpToolRegistry.Create;
begin
  inherited Create;
  FTools := TList<IMcpTool>.Create;
end;

destructor TMcpToolRegistry.Destroy;
begin
  FTools.Free;
  inherited Destroy;
end;

function TMcpToolRegistry.GetCount: Integer;
begin
  Result := FTools.Count;
end;

function TMcpToolRegistry.GetTool(AIndex: Integer): IMcpTool;
begin
  if (AIndex < 0) or (AIndex >= FTools.Count) then
    raise EMcpException.CreateFmt(SToolIndex, [AIndex]);
  Result := FTools[AIndex];
end;

procedure TMcpToolRegistry.Add(const ATool: IMcpTool);
begin
  if not Assigned(ATool) then
    raise EMcpException.Create(SNoTool);
  if Assigned(Find(ATool.GetName)) then
    raise EMcpException.CreateFmt(SDuplicateTool, [ATool.GetName]);
  FTools.Add(ATool);
end;

function TMcpToolRegistry.Find(const AName: string): IMcpTool;
var
  LTool: IMcpTool;
begin
  for LTool in FTools do
    if LTool.GetName = AName then
      Exit(LTool);
  Result := nil;
end;

end.
