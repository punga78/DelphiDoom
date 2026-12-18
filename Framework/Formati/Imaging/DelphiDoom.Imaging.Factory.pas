{******************************************************************************}
{                                                                              }
{  DelphiDoom: Imaging library - the factory: the composition root             }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Imaging.Factory;

{$I DelphiDoom.Imaging.inc}

interface

uses
  DelphiDoom.Imaging.Intf,
  DelphiDoom.Imaging.ImagingThumbnailBuilder.Intf, DelphiDoom.Imaging.ImagingSineTable.Intf, DelphiDoom.Imaging.ImagingSpanGrower.Intf, DelphiDoom.Imaging.ImagingPatchReader.Intf, DelphiDoom.Imaging.ImagingColorFlatBuilder.Intf, DelphiDoom.Imaging.ImagingRandom.Intf, DelphiDoom.Imaging.ImagingHiResTableBuilder.Intf, DelphiDoom.Imaging.ImagingFixedColumnBuilder.Intf, DelphiDoom.Imaging.ImagingColumnRebuilder.Intf, DelphiDoom.Imaging.ImagingFlatShrinker.Intf, DelphiDoom.Imaging.ImagingFlatReader.Intf, DelphiDoom.Imaging.ImagingColorPatchBuilder.Intf, DelphiDoom.Imaging.ImagingWallScale.Intf, DelphiDoom.Imaging.ImagingMeltWipe.Intf, DelphiDoom.Imaging.ImagingColumnPainter.Intf, DelphiDoom.Imaging.ImagingColumnExpander.Intf;

type
  /// <summary>The only place that knows the classes behind the contracts of the library</summary>
  TImagingFactory = class sealed
  public
    /// <summary>The painter of the posts of a column</summary>
    class function CreateColumnPainter: IImagingColumnPainter; static;
    /// <summary>The writer of the posts of a column from its transparency marks</summary>
    class function CreateColumnRebuilder: IImagingColumnRebuilder; static;
    /// <summary>The builder of the columns of fixed height</summary>
    class function CreateFixedColumnBuilder: IImagingFixedColumnBuilder; static;
    /// <summary>A patch reader that paints with the painter that it gets (nil: the standard one)</summary>
    class function CreatePatchReader(const APainter: IImagingColumnPainter = nil): IImagingPatchReader; static;
    /// <summary>The decoder of the lump of a flat</summary>
    class function CreateFlatReader: IImagingFlatReader; static;
    /// <summary>The reduction of a flat to 64x64</summary>
    class function CreateFlatShrinker: IImagingFlatShrinker; static;
    /// <summary>The enlargement of a 64x64 flat</summary>
    class function CreateSpanGrower: IImagingSpanGrower; static;
    /// <summary>The enlargement of a column</summary>
    class function CreateColumnExpander: IImagingColumnExpander; static;
    /// <summary>The builder of the color tables of the high resolution textures</summary>
    class function CreateHiResTableBuilder: IImagingHiResTableBuilder; static;
    /// <summary>The melt of the screen</summary>
    /// <param name="ARandom">The random numbers that decide when each column starts</param>
    class function CreateMeltWipe(const ARandom: IImagingRandom): IImagingMeltWipe; static;
    /// <summary>The table of the sines that the engine has, computed</summary>
    class function CreateSineTable: IImagingSineTable; static;
    /// <summary>The scale of the texture of a wall at an angle</summary>
    /// <param name="ASines">The sines to use (nil: the computed table of the engine)</param>
    class function CreateWallScale(const ASines: IImagingSineTable = nil): IImagingWallScale; static;
    /// <summary>The builder of the picture of a saved game</summary>
    /// <param name="AColors">The search of the nearest color of the palette</param>
    class function CreateThumbnailBuilder(const AColors: IImagingColorIndex): IImagingThumbnailBuilder; static;
    /// <summary>The writer of a patch from a picture of 32 bit colors</summary>
    /// <param name="AColors">The search of the nearest color of the palette</param>
    class function CreateColorPatchBuilder(const AColors: IImagingColorIndex): IImagingColorPatchBuilder; static;
    /// <summary>The writer of a flat from a picture of 32 bit colors</summary>
    /// <param name="AColors">The search of the nearest color of the palette</param>
    class function CreateColorFlatBuilder(const AColors: IImagingColorIndex): IImagingColorFlatBuilder; static;
  end;

implementation

uses
  DelphiDoom.Imaging.ColumnPainter, DelphiDoom.Imaging.ColumnRebuilder,
  DelphiDoom.Imaging.FixedColumn, DelphiDoom.Imaging.PatchReader,
  DelphiDoom.Imaging.FlatReader, DelphiDoom.Imaging.FlatShrinker,
  DelphiDoom.Imaging.SpanGrower, DelphiDoom.Imaging.ColumnExpander,
  DelphiDoom.Imaging.HiResTables, DelphiDoom.Imaging.MeltWipe,
  DelphiDoom.Imaging.SineTable, DelphiDoom.Imaging.WallScale,
  DelphiDoom.Imaging.ThumbnailBuilder, DelphiDoom.Imaging.PatchWriter,
  DelphiDoom.Imaging.ColorPatchBuilder, DelphiDoom.Imaging.ColorFlatBuilder;

{ TImagingFactory }

class function TImagingFactory.CreateColumnPainter: IImagingColumnPainter;
begin
  Result := TImagingColumnPainter.Create;
end;

class function TImagingFactory.CreateColumnRebuilder: IImagingColumnRebuilder;
begin
  Result := TImagingColumnRebuilder.Create;
end;

class function TImagingFactory.CreateFixedColumnBuilder: IImagingFixedColumnBuilder;
begin
  Result := TImagingFixedColumnBuilder.Create;
end;

class function TImagingFactory.CreatePatchReader(
  const APainter: IImagingColumnPainter): IImagingPatchReader;
begin
  if Assigned(APainter) then
    Result := TImagingPatchReader.Create(APainter)
  else
    Result := TImagingPatchReader.Create(TImagingColumnPainter.Create);
end;

class function TImagingFactory.CreateFlatReader: IImagingFlatReader;
begin
  Result := TImagingFlatReader.Create;
end;

class function TImagingFactory.CreateFlatShrinker: IImagingFlatShrinker;
begin
  Result := TImagingFlatShrinker.Create;
end;

class function TImagingFactory.CreateSpanGrower: IImagingSpanGrower;
begin
  Result := TImagingSpanGrower.Create;
end;

class function TImagingFactory.CreateColumnExpander: IImagingColumnExpander;
begin
  Result := TImagingColumnExpander.Create;
end;

class function TImagingFactory.CreateHiResTableBuilder: IImagingHiResTableBuilder;
begin
  Result := TImagingHiResTableBuilder.Create;
end;

class function TImagingFactory.CreateMeltWipe(const ARandom: IImagingRandom): IImagingMeltWipe;
begin
  Result := TImagingMeltWipe.Create(ARandom);
end;

class function TImagingFactory.CreateSineTable: IImagingSineTable;
begin
  Result := TImagingFixedSineTable.Create;
end;

class function TImagingFactory.CreateWallScale(const ASines: IImagingSineTable): IImagingWallScale;
begin
  if Assigned(ASines) then
    Result := TImagingWallScale.Create(ASines)
  else
    Result := TImagingWallScale.Create(TImagingFixedSineTable.Create);
end;

class function TImagingFactory.CreateThumbnailBuilder(
  const AColors: IImagingColorIndex): IImagingThumbnailBuilder;
begin
  Result := TImagingThumbnailBuilder.Create(AColors);
end;

class function TImagingFactory.CreateColorPatchBuilder(
  const AColors: IImagingColorIndex): IImagingColorPatchBuilder;
begin
  Result := TImagingColorPatchBuilder.Create(TImagingPatchWriter.Create, AColors);
end;

class function TImagingFactory.CreateColorFlatBuilder(
  const AColors: IImagingColorIndex): IImagingColorFlatBuilder;
begin
  Result := TImagingColorFlatBuilder.Create(AColors);
end;

end.
