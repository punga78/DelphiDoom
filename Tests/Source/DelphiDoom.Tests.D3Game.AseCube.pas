{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - an ASE file with a cube      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.AseCube;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>An ASE file with a cube of side 16 around the origin, for the tests</summary>
  TD3AseCube = class
  public
    /// <summary>The text of the file; its material is <c>textures/solid.tga</c></summary>
    class function Text: AnsiString; static;
  end;

implementation

uses
  System.SysUtils;

class function TD3AseCube.Text: AnsiString;
const
  // the corner i has x, y and z positive where the bits 0, 1 and 2 of i are set; counter clockwise from outside
  FACES: array[0..11] of array[0..2] of Integer = (
    (0, 2, 3), (0, 3, 1), (4, 5, 7), (4, 7, 6), (0, 1, 5), (0, 5, 4),
    (2, 6, 7), (2, 7, 3), (0, 4, 6), (0, 6, 2), (1, 3, 7), (1, 7, 5));
  SSide: array[Boolean] of AnsiString = ('-8', '8');
var
  LIndex: Integer;
begin
  Result := '*MATERIAL_LIST {'#10'*MATERIAL_COUNT 1'#10'*MATERIAL 0 {'#10'*MAP_DIFFUSE {'#10 +
    '*BITMAP "\\server\doom\base\textures\solid.tga"'#10'}'#10'}'#10'}'#10'*GEOMOBJECT {'#10'*NODE_TM {'#10 +
    '*TM_ROW0 1 0 0'#10'*TM_ROW1 0 1 0'#10'*TM_ROW2 0 0 1'#10'*TM_ROW3 0 0 0'#10'}'#10'*MESH {'#10 +
    '*MESH_NUMVERTEX 8'#10'*MESH_NUMFACES 12'#10'*MESH_VERTEX_LIST {'#10;
  for LIndex := 0 to 7 do
    Result := Result + '*MESH_VERTEX ' + AnsiString(IntToStr(LIndex)) + ' ' + SSide[(LIndex and 1) <> 0] + ' ' +
      SSide[(LIndex and 2) <> 0] + ' ' + SSide[(LIndex and 4) <> 0] + #10;
  Result := Result + '}'#10'*MESH_FACE_LIST {'#10;
  for LIndex := 0 to High(FACES) do
    Result := Result + AnsiString(Format('*MESH_FACE %d: A: %d B: %d C: %d AB: 1 BC: 1 CA: 1',
      [LIndex, FACES[LIndex][0], FACES[LIndex][1], FACES[LIndex][2]])) + #10;
  Result := Result + '}'#10'}'#10'*MATERIAL_REF 0'#10'}'#10;
end;

end.
