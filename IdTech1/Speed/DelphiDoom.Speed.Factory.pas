{******************************************************************************}
{                                                                              }
{  DelphiDoom: speed library - the factory: the composition root               }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Speed.Factory;

{$I DelphiDoom.Speed.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Logging.Intf, DelphiDoom.Speed.Intf, DelphiDoom.Speed.CarSpriteBuilder, DelphiDoom.Speed.SkyTextures,
  DelphiDoom.GameData.Intf, DelphiDoom.Speed.CarPictures.Types, DelphiDoom.Speed.FileSource.Intf,
  DelphiDoom.Speed.GamePalettes.Intf, DelphiDoom.Speed.CarPreview.Intf;

type
  /// <summary>The only place that knows the classes behind the contracts of the library</summary>
  TSpeedFactory = class
  strict private
    class function CarAxes: TSpeedModelAxes; static;
  public
    /// <summary>Opens the container SPEEDH.JCL; ESpeedException when it is not a JCL container</summary>
    class function OpenContainer(const APath: string): ISpeedContainer; static;
    /// <summary>A container held in memory</summary>
    class function OpenContainerBytes(const ABytes: TBytes): ISpeedContainer; static;
    /// <summary>Builds the palette builder with the standard color matcher.</summary>
    class function CreatePaletteBuilder: ISpeedPaletteBuilder; static;
    /// <summary>Builds the decoder of IS2 pictures.</summary>
    class function CreateBitmapDecoder: ISpeedBitmapDecoder; static;
    /// <summary>Builds the builder of the 4096 x 4096 circuit floors.</summary>
    class function CreateMapBitmapBuilder: ISpeedMapBitmapBuilder; static;
    /// <summary>Builds the reader of CIRCUITS.LST that reports warnings to the given log.</summary>
    class function CreateCircuitReader(const ALog: ILog): ISpeedCircuitReader; static;
    /// <summary>
    /// Builds the converter of a circuit into the lumps of a Doom level, reporting warnings to the given log.
    /// </summary>
    class function CreateLevelBuilder(const ALog: ILog): ISpeedLevelBuilder; static;
    /// <summary>The translator of the whole game, with the patch options of Speed</summary>
    class function CreateTranslator(const ALog: ILog): ISpeedTranslator; static;
    /// <summary>The builder of the sprites of the cars (the models drawn from five sides), with the axes of the models of the game</summary>
    class function CreateCarSpriteBuilder: TSpeedCarSpriteBuilder; static;
    /// <summary>Adds the sky textures of the circuits (the clouds and the mountains as one picture) to a WAD</summary>
    class function AppendSkyTextures(const AWad: IGameWadComposer): TArray<TSpeedSkyEntry>; static;
    /// <summary>
    ///   The turning car of the menu (mn_drawmodel of the fork): the models and the textures from AFiles, the
    ///   colors from APalettes, the problems of a model in ALog
    /// </summary>
    class function CreateCarPreview(const AFiles: ISpeedFileSource; const APalettes: ISpeedGamePalettes;
      const ALog: ILog): ISpeedCarPreview; static;
  end;

implementation

uses
  System.Classes,
  DelphiDoom.Palette.Intf, DelphiDoom.Palette.Factory, DelphiDoom.GameData.Types,
  DelphiDoom.GameData.Factory,
  DelphiDoom.Speed.Container, DelphiDoom.Speed.PaletteBuilder, DelphiDoom.Speed.Is2Decoder,
  DelphiDoom.Speed.MapBitmapBuilder, DelphiDoom.Speed.CircuitReader, DelphiDoom.Speed.LevelBuilder,
  DelphiDoom.Speed.FontBuilder, DelphiDoom.Speed.Translator, DelphiDoom.Models.I3d.Intf,
  DelphiDoom.Models.I3dMeshBuilder.Intf,
  DelphiDoom.Models.I3d.Factory, DelphiDoom.Speed.CarPreview;

{ TSpeedFactory }

class function TSpeedFactory.OpenContainer(const APath: string): ISpeedContainer;
begin
  Result := TSpeedContainer.Create(TFileStream.Create(APath, fmOpenRead or fmShareDenyNone), True);
end;

class function TSpeedFactory.OpenContainerBytes(const ABytes: TBytes): ISpeedContainer;
begin
  Result := TSpeedContainer.Create(TBytesStream.Create(ABytes), True);
end;

class function TSpeedFactory.CreatePaletteBuilder: ISpeedPaletteBuilder;
begin
  Result := TSpeedPaletteBuilder.Create(TPaletteFactory.CreateColorMatcher);
end;

class function TSpeedFactory.CreateBitmapDecoder: ISpeedBitmapDecoder;
begin
  Result := TSpeedIs2Decoder.Create;
end;

class function TSpeedFactory.CreateMapBitmapBuilder: ISpeedMapBitmapBuilder;
begin
  Result := TSpeedMapBitmapBuilder.Create;
end;

class function TSpeedFactory.CreateCircuitReader(const ALog: ILog): ISpeedCircuitReader;
begin
  Result := TSpeedCircuitReader.Create(ALog);
end;

class function TSpeedFactory.CreateLevelBuilder(const ALog: ILog): ISpeedLevelBuilder;
begin
  Result := TSpeedLevelBuilder.Create(ALog);
end;

class function TSpeedFactory.CreateTranslator(const ALog: ILog): ISpeedTranslator;
var
  LMatcher: IColorMatcher;
  LPatches: IGamePatchBuilder;
begin
  LMatcher := TPaletteFactory.CreateColorMatcher;
  LPatches := TGameDataFactory.CreatePatchBuilder(TGamePatchOptions.Speed, LMatcher);
  Result := TSpeedTranslator.Create(ALog, LMatcher, LPatches, TSpeedPaletteBuilder.Create(LMatcher),
    TSpeedIs2Decoder.Create, TSpeedCircuitReader.Create(ALog), TSpeedLevelBuilder.Create(ALog),
    TSpeedFontBuilder.Create(LPatches, LMatcher), TSpeedMapBitmapBuilder.Create);
end;

class function TSpeedFactory.AppendSkyTextures(const AWad: IGameWadComposer): TArray<TSpeedSkyEntry>;
begin
  Result := TSpeedSkyTextures.Append(AWad,
    TGameDataFactory.CreatePatchBuilder(TGamePatchOptions.Speed, TPaletteFactory.CreateColorMatcher),
    TGamePatchOptions.Speed.TransparentIndex);
end;

class function TSpeedFactory.CarAxes: TSpeedModelAxes;
begin
  // the cars in a model of the game: the front is +Z, the left +X and the top +Y (read on the extents of the models)
  Result.ForwardAxis := 2;
  Result.ForwardSign := 1;
  Result.LeftAxis := 0;
  Result.LeftSign := 1;
  Result.UpAxis := 1;
  Result.UpSign := 1;
end;

class function TSpeedFactory.CreateCarSpriteBuilder: TSpeedCarSpriteBuilder;
const
  CAR_LENGTH_PIXELS = 112;
  CAR_EYE_DEGREES = 15;
begin
  Result := TSpeedCarSpriteBuilder.Create(TI3dFactory.CreateParser, TI3dFactory.CreateRenderer,
    function: II3dMeshBuilder
    begin
      Result := TI3dFactory.CreateMeshBuilder;
    end,
    TGameDataFactory.CreatePatchBuilder(TGamePatchOptions.Speed, TPaletteFactory.CreateColorMatcher), CarAxes,
    CAR_LENGTH_PIXELS, CAR_EYE_DEGREES, TGamePatchOptions.Speed.TransparentIndex);
end;

class function TSpeedFactory.CreateCarPreview(const AFiles: ISpeedFileSource; const APalettes: ISpeedGamePalettes;
  const ALog: ILog): ISpeedCarPreview;
const
  // the menu of the fork looked at the car from Pi / 6 over the horizon; the car fits in the corner of the menu
  PREVIEW_LENGTH_PIXELS = 96;
  PREVIEW_EYE_DEGREES = 30;
begin
  Result := TSpeedCarPreview.Create(TI3dFactory.CreateParser, TI3dFactory.CreateRenderer,
    function: II3dMeshBuilder
    begin
      Result := TI3dFactory.CreateMeshBuilder;
    end,
    AFiles, APalettes, ALog, CarAxes, PREVIEW_LENGTH_PIXELS, PREVIEW_EYE_DEGREES,
    TGamePatchOptions.Speed.TransparentIndex);
end;

end.
