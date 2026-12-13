{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests - synthetic data of the Doom 3 map viewer            }
{                                                                              }
{  Every text and file is written for the tests: nothing comes from the game.  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.View.Data;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Decl.Intf, DelphiDoom.MapFile.Map,
  DelphiDoom.MapFile.Proc.ProcFile, DelphiDoom.Tests.Wad.MemoryDisk;

type
  /// <summary>Materials, a level and images made up for the tests of the viewer</summary>
  TD3ViewTestData = class sealed
  public
    const
      BASE_PATH = 'c:\d3';
      GAME_FOLDER = 'c:\d3\base\';
      MATERIALS: AnsiString =
        'textures/t/wall { bumpmap textures/t/wall_local diffusemap textures/t/wall_d ' +
        'specularmap textures/t/wall_s }'#10 +
        'textures/t/grate { { blend diffusemap map textures/t/grate alphaTest 0.5 } }'#10 +
        'textures/t/decal { polygonOffset'#10 +
        '{ blend filter map textures/t/stain } }'#10 +
        'textures/t/caulk { nonsolid noshadows }'#10 +
        'textures/t/editor { qer_editorimage textures/t/ed.tga'#10 +
        'bumpmap textures/t/ed_local }'#10;
      // the area of the world and the model of an entity; the triangle of caulk must not be drawn
      PROC: AnsiString =
        'mapProcFile003'#10 +
        'model { "_area0" 2'#10 +
        '{ "textures/t/wall" 3 3 ( 0 0 0 0 0 0 0 1 ) ( 64 0 0 1 0 0 0 1 ) ( 0 64 0 0 1 0 0 1 ) 0 1 2 }'#10 +
        '{ "textures/t/caulk" 3 3 ( 0 0 9 0 0 0 0 1 ) ( 8 0 9 1 0 0 0 1 ) ( 0 8 9 0 1 0 0 1 ) 0 1 2 }'#10 +
        '}'#10 +
        'model { "func_static_1" 1'#10 +
        '{ "textures/t/decal" 3 3 ( 1 0 0 0 0 0 0 1 ) ( 2 0 0 1 0 0 0 1 ) ( 1 1 0 0 1 0 0 1 ) 0 1 2 }'#10 +
        '}'#10;
      MAP: AnsiString =
        'Version 2'#10 +
        '{ "classname" "worldspawn" }'#10 +
        '{ "classname" "func_static" "name" "func_static_1" "model" "func_static_1" "origin" "100 0 8" ' +
        '"angle" "90" }'#10 +
        '{ "classname" "info_player_start" "name" "start" "origin" "10 20 30" "angle" "180" }'#10;
    /// <summary>A TGA of one color, 24 bit, uncompressed</summary>
    class function Tga(const AWidth, AHeight: Integer; const ARed, AGreen, ABlue: Byte): TBytes; static;
    /// <summary>A DDS of one color, 32 bit, uncompressed, one level</summary>
    class function Dds(const AWidth, AHeight: Integer; const ARed, AGreen, ABlue: Byte): TBytes; static;
    /// <summary>A disk with the materials, the level <c>a</c> and the image of the wall</summary>
    class function CreateDisk: TMemoryGameDisk; static;
    /// <summary>A started file system over the disk</summary>
    class function CreateFileSystem(const ADisk: IGameDisk): IGameFileSystem; static;
    /// <summary>A manager with the materials of the tests</summary>
    class function CreateDecls: IDeclManager; static;
    /// <summary>The level of the tests; the caller owns it</summary>
    class function ParseProc: TProcFile; static;
    /// <summary>The entities of the tests; the caller owns it</summary>
    class function ParseMap(const AText: AnsiString): TMapFile; static;
  end;

implementation

uses
  DelphiDoom.Wad.Fs.Types, DelphiDoom.Wad.Fs.Factory, DelphiDoom.Decl.Factory, DelphiDoom.Decl.Source.Memory,
  DelphiDoom.MapFile.Factory, DelphiDoom.MapFile.Proc.Factory, DelphiDoom.Texture.Dds.Types;

class function TD3ViewTestData.Tga(const AWidth, AHeight: Integer; const ARed, AGreen, ABlue: Byte): TBytes;
var
  LIndex: Integer;
begin
  SetLength(Result, 18 + AWidth * AHeight * 3);
  FillChar(Result[0], 18, 0);
  Result[2] := 2;
  Result[12] := AWidth and $FF;
  Result[13] := AWidth shr 8;
  Result[14] := AHeight and $FF;
  Result[15] := AHeight shr 8;
  Result[16] := 24;
  for LIndex := 0 to AWidth * AHeight - 1 do
  begin
    Result[18 + LIndex * 3] := ABlue;
    Result[19 + LIndex * 3] := AGreen;
    Result[20 + LIndex * 3] := ARed;
  end;
end;

class function TD3ViewTestData.Dds(const AWidth, AHeight: Integer; const ARed, AGreen, ABlue: Byte): TBytes;
var
  LHeader: TDdsHeader;
  LMagic: Cardinal;
  LIndex: Integer;
  LOffset: Integer;
begin
  FillChar(LHeader, SizeOf(LHeader), 0);
  LHeader.Size := DDS_HEADER_SIZE;
  LHeader.Flags := DDSF_CAPS or DDSF_HEIGHT or DDSF_WIDTH or DDSF_PIXELFORMAT;
  LHeader.Width := AWidth;
  LHeader.Height := AHeight;
  LHeader.PixelFormat.Size := DDS_PIXEL_FORMAT_SIZE;
  LHeader.PixelFormat.Flags := DDSF_RGBA;
  LHeader.PixelFormat.RGBBitCount := 32;
  LHeader.PixelFormat.RBitMask := $00FF0000;
  LHeader.PixelFormat.GBitMask := $0000FF00;
  LHeader.PixelFormat.BBitMask := $000000FF;
  LHeader.PixelFormat.ABitMask := $FF000000;
  SetLength(Result, DDS_FILE_PREFIX_SIZE + AWidth * AHeight * 4);
  LMagic := DDS_MAGIC;
  Move(LMagic, Result[0], 4);
  Move(LHeader, Result[4], SizeOf(LHeader));
  for LIndex := 0 to AWidth * AHeight - 1 do
  begin
    LOffset := DDS_FILE_PREFIX_SIZE + LIndex * 4;
    Result[LOffset] := ABlue;
    Result[LOffset + 1] := AGreen;
    Result[LOffset + 2] := ARed;
    Result[LOffset + 3] := 255;
  end;
end;

class function TD3ViewTestData.CreateDisk: TMemoryGameDisk;
begin
  Result := TMemoryGameDisk.Create;
  Result.AddText(GAME_FOLDER + 'materials\test.mtr', string(MATERIALS));
  Result.AddText(GAME_FOLDER + 'maps\a.proc', string(PROC));
  Result.AddText(GAME_FOLDER + 'maps\a.map', string(MAP));
  Result.AddFile(GAME_FOLDER + 'textures\t\wall_d.tga', Tga(2, 2, 10, 20, 30));
end;

class function TD3ViewTestData.CreateFileSystem(const ADisk: IGameDisk): IGameFileSystem;
var
  LSettings: TGameFsSettings;
begin
  LSettings := Default(TGameFsSettings);
  LSettings.BasePath := BASE_PATH;
  Result := TGameFileSystemFactory.CreateWithDisk(ADisk, LSettings);
  Result.Startup;
end;

class function TD3ViewTestData.CreateDecls: IDeclManager;
var
  LSource: TDeclMemorySource;
begin
  LSource := TDeclMemorySource.Create;
  LSource.Add('materials/test.mtr', MATERIALS);
  Result := TDeclFactory.CreateStandardManager(LSource);
end;

class function TD3ViewTestData.ParseProc: TProcFile;
begin
  Result := TProcFileFactory.CreateReader(nil).ParseText(PROC, 'maps/a');
end;

class function TD3ViewTestData.ParseMap(const AText: AnsiString): TMapFile;
begin
  Result := TMapFileFactory.CreateReader(nil).ParseText(AText, 'maps/a');
end;

end.
