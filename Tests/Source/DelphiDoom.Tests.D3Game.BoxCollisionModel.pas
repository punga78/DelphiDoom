{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the .cm file of a box        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.BoxCollisionModel;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>The collision model of a box of side 16 around the origin, written by the collision library</summary>
  TD3BoxCollisionModel = class
  public
    /// <summary>
    ///   The text of the .cm file whose model is named <c>AModelName</c> (the render model it stands for, as
    ///   <c>models/box.lwo</c>); its material is <c>textures/solid</c>
    /// </summary>
    class function Text(const AModelName: AnsiString): AnsiString; static;
  end;

implementation

uses
  DelphiDoom.Collision.Model, DelphiDoom.Collision.Builder, DelphiDoom.Collision.Factory,
  DelphiDoom.Collision.CmFile.Writer, DelphiDoom.MapFile.Intf, DelphiDoom.MapFile.Map, DelphiDoom.MapFile.Factory,
  DelphiDoom.Tests.D3Game.MapRig;

class function TD3BoxCollisionModel.Text(const AModelName: AnsiString): AnsiString;
const
  SPlanes: array[0..5] of AnsiString = ('1 0 0 -8', '-1 0 0 -8', '0 1 0 -8', '0 -1 0 -8', '0 0 1 -8', '0 0 -1 -8');
var
  LRig: TD3MapRig;
  LReader: IMapFileReader;
  LMap: TMapFile;
  LBuilder: TCollisionModelBuilder;
  LModel: TCollisionModel;
  LText: AnsiString;
  LIndex: Integer;
begin
  LText := 'Version 2'#10'{'#10'"classname" "func_static"'#10'"name" "' + AModelName + '"'#10'{'#10'brushDef3'#10 +
    '{'#10;
  for LIndex := Low(SPlanes) to High(SPlanes) do
    LText := LText + '( ' + SPlanes[LIndex] + ' ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10;
  LText := LText + '}'#10'}'#10'}'#10;
  // the rig gives the files, the log and the catalog of the materials that the builder reads
  LRig := TD3MapRig.Create;
  try
    LReader := TMapFileFactory.CreateReader(LRig.Scripts.Files, LRig.Scripts.Log);
    LMap := LReader.ParseText(LText, 'box');
    try
      LBuilder := TCollisionFactory.CreateBuilder(nil);
      try
        LModel := LBuilder.BuildFromEntity(LMap.GetEntity(0), LRig.Catalog, 0);
        try
          Result := AnsiString(TCollisionFileWriter.ToText([LModel], 0));
        finally
          LModel.Free;
        end;
      finally
        LBuilder.Free;
      end;
    finally
      LMap.Free;
    end;
  finally
    LRig.Free;
  end;
end;

end.
