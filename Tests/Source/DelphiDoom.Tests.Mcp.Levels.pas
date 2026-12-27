{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - livelli descritti in JSON                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.Levels;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DelphiDoom.Mcp.LevelMap.Types,
  DelphiDoom.Mcp.LevelDescription.Types;

const
  /// <summary>Una stanza di 256 x 256 con la partenza al centro e un'uscita a ovest</summary>
  TEST_ROOM = '{"sectors":[{"id":"stanza","points":[[0,0],[0,256],[256,256],[256,0]]}],' +
    '"lines":[{"from":[0,0],"to":[0,256],"special":11}],' +
    '"things":[{"type":1,"x":128,"y":128,"angle":90}]}';

  /// <summary>
  ///   Tre stanze: la sala (0..512), una porta (512..528, soffitto al pavimento, DR 1 dalla
  ///   sala e dall'uscita, con la porta dietro la linea) e la stanza dell'uscita (528..784)
  /// </summary>
  TEST_THREE_ROOMS = '{"sectors":[' +
    '{"id":"sala","points":[[0,0],[0,256],[512,256],[512,0]]},' +
    '{"id":"porta","points":[[512,96],[512,160],[528,160],[528,96]],"ceilingHeight":0},' +
    '{"id":"uscita","points":[[528,0],[528,256],[784,256],[784,0]]}],' +
    '"lines":[{"from":[512,160],"to":[512,96],"special":1,"front":{"upper":"BIGDOOR2"}},' +
    '{"from":[528,96],"to":[528,160],"special":1,"front":{"upper":"BIGDOOR2"}},' +
    '{"from":[784,0],"to":[784,256],"special":11}],' +
    '"things":[{"type":1,"x":64,"y":128,"angle":0},{"type":3004,"x":650,"y":128}]}';

type
  /// <summary>Descrizioni e mappe costruite dal JSON con il lettore e il compilatore veri</summary>
  TMcpTestLevels = class
  public
    /// <summary>La descrizione del JSON AText</summary>
    class function Describe(const AText: string): TMcpLevelDescription; static;
    /// <summary>La mappa del JSON AText</summary>
    class function Compile(const AText: string): TMcpLevelMap; static;
    /// <summary>L'indice della linea da (AX1, AY1) a (AX2, AY2), in un verso o nell'altro; -1 se non c'e'</summary>
    class function FindLine(const AMap: TMcpLevelMap; AX1, AY1, AX2, AY2: Integer): Integer; static;
  end;

implementation

uses
  DelphiDoom.Mcp.LevelDescriptionReader,
  DelphiDoom.Mcp.LevelCompiler;

{ TMcpTestLevels }

class function TMcpTestLevels.Describe(const AText: string): TMcpLevelDescription;
var
  LObject: TJSONObject;
begin
  LObject := TJSONObject.ParseJSONValue(AText) as TJSONObject;
  try
    Result := TMcpLevelDescriptionReader.Read(LObject);
  finally
    LObject.Free;
  end;
end;

class function TMcpTestLevels.Compile(const AText: string): TMcpLevelMap;
var
  LCompiler: TMcpLevelCompiler;
begin
  LCompiler := TMcpLevelCompiler.Create;
  try
    Result := LCompiler.Compile(Describe(AText));
  finally
    LCompiler.Free;
  end;
end;

class function TMcpTestLevels.FindLine(const AMap: TMcpLevelMap; AX1, AY1, AX2, AY2: Integer): Integer;
var
  LIndex: Integer;
  LStart: TMcpMapVertex;
  LEnd: TMcpMapVertex;
begin
  for LIndex := 0 to High(AMap.Lines) do
  begin
    LStart := AMap.Vertices[AMap.Lines[LIndex].Vertex1];
    LEnd := AMap.Vertices[AMap.Lines[LIndex].Vertex2];
    if ((LStart.X = AX1) and (LStart.Y = AY1) and (LEnd.X = AX2) and (LEnd.Y = AY2)) or
      ((LStart.X = AX2) and (LStart.Y = AY2) and (LEnd.X = AX1) and (LEnd.Y = AY1)) then
      Exit(LIndex);
  end;
  Result := -1;
end;

end.
