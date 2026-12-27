{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - costruttore di nodi finto                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.FakeNodeBuilder;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Mcp.LevelMap.Types,
  DelphiDoom.Mcp.NodeBuilder.Intf;

type
  /// <summary>
  ///   Rende i lump ricevuti con tre lump di nodi finti (SEGS, SSECTORS, NODES di 28 byte a zero)
  ///   e, se chiesti, un marcatore GL e GL_VERT; ricorda l'ultima chiamata. Con FailWith solleva
  ///   un EMcpToolException con quel testo
  /// </summary>
  TFakeMcpNodeBuilder = class(TInterfacedObject, IMcpNodeBuilder)
  public
    Calls: Integer;
    LastMapName: string;
    LastLumps: TArray<TMcpLump>;
    LastGlNodes: Boolean;
    FailWith: string;
    function Build(const AMapName: string; const ALumps: TArray<TMcpLump>; AGlNodes: Boolean): TMcpNodeBuildResult;
  end;

implementation

uses
  DelphiDoom.Mcp.Types;

{ TFakeMcpNodeBuilder }

function TFakeMcpNodeBuilder.Build(const AMapName: string; const ALumps: TArray<TMcpLump>;
  AGlNodes: Boolean): TMcpNodeBuildResult;
var
  LZero: TBytes;
  LLump: TMcpLump;
begin
  Inc(Calls);
  LastMapName := AMapName;
  LastLumps := ALumps;
  LastGlNodes := AGlNodes;
  if FailWith <> '' then
    raise EMcpToolException.Create(FailWith);
  Result := Default(TMcpNodeBuildResult);
  SetLength(LZero, 28);
  FillChar(LZero[0], Length(LZero), 0);
  for LLump in ALumps do
    if not SameText(LLump.Name, 'SEGS') and not SameText(LLump.Name, 'SSECTORS') and
      not SameText(LLump.Name, 'NODES') then
      Result.MapLumps := Result.MapLumps + [LLump];
  Result.MapLumps := Result.MapLumps + [TMcpLump.Create('SEGS', Copy(LZero, 0, 12)),
    TMcpLump.Create('SSECTORS', Copy(LZero, 0, 4)), TMcpLump.Create('NODES', LZero)];
  if AGlNodes then
    Result.GlLumps := [TMcpLump.Create('GL_' + AMapName, nil), TMcpLump.Create('GL_VERT', Copy(LZero, 0, 8))];
  Result.Messages := ['finto'];
end;

end.
