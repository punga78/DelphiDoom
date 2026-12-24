{******************************************************************************}
{                                                                              }
{  DelphiDoom: palette library - the factory: the composition root              }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Palette.Factory;

interface

uses
  DelphiDoom.Palette.Types, DelphiDoom.Palette.Intf;

type
  /// <summary>The only place that knows the classes behind the contracts of the palette library</summary>
  TPaletteFactory = class
  public
    /// <summary>
    /// Creates the nearest-color matcher.
    /// </summary>
    class function CreateColorMatcher: IColorMatcher; static;
    /// <summary>
    ///   Creates the builder of PLAYPAL, COLORMAP and FOGMAP that finds colors with AMatcher and shifts the palettes as
    ///   AProfile says.
    /// </summary>
    /// <param name="AProfile">TPaletteProfiles.Doom (Doom, Heretic, Strife) or .Hexen</param>
    class function CreatePaletteBuilder(const AMatcher: IColorMatcher;
      const AProfile: TPaletteProfile): IPaletteBuilder; static;
    /// <summary>
    /// Creates the builder of translation tables between two palettes.
    /// </summary>
    class function CreateTranslationBuilder(const AMatcher: IColorMatcher): ITranslationBuilder; static;
    /// <summary>
    /// Creates the player translation tables of Doom (green ramp to gray, brown and red).
    /// </summary>
    class function CreateDoomPlayerTranslations: IPlayerTranslations; static;
    /// <summary>
    /// Creates the player translation tables of Heretic (identity tables, as in the original).
    /// </summary>
    class function CreateHereticPlayerTranslations: IPlayerTranslations; static;
    /// <summary>
    /// Creates the player and character translation tables of Strife (seven tables).
    /// </summary>
    class function CreateStrifePlayerTranslations: IPlayerTranslations; static;
    /// <summary>
    /// Creates the gamma ramps provider.
    /// </summary>
    class function CreateGammaTables: IGammaTables; static;
    /// <summary>
    /// Creates the helper that fixes colormaps and fog maps after loading.
    /// </summary>
    class function CreateColormapPreparer: IColormapPreparer; static;
    /// <summary>
    /// Creates the calculator of the zlight and scalelight tables.
    /// </summary>
    class function CreateLightTableCalculator: ILightTableCalculator; static;
    /// <summary>
    /// Creates the registry that resolves color-translation region names to slots.
    /// </summary>
    class function CreateTranslationNames: ITranslationNames; static;
    /// <summary>
    /// Creates the provider of the precalculated color tables.
    /// </summary>
    class function CreatePrecalcTables: IPrecalcTables; static;
    /// <summary>
    /// Creates the fixer of reserved palette colors in a buffer.
    /// </summary>
    class function CreateBufferFixer: IPaletteBufferFixer; static;
    /// <summary>
    ///   Creates the unpacker that turns palettes into 32 bit colors through AConverter.
    /// </summary>
    /// <param name="AConverter">The converter of Framework\Sistema\Video (TVideoFactory)</param>
    class function CreatePaletteUnpacker(const AConverter: IPaletteConverter): IPaletteUnpacker; static;
  end;

implementation

uses
  DelphiDoom.Palette.ColorMatcher, DelphiDoom.Palette.Builder, DelphiDoom.Palette.TranslationBuilder,
  DelphiDoom.Palette.PlayerTranslations.Doom, DelphiDoom.Palette.PlayerTranslations.Heretic,
  DelphiDoom.Palette.PlayerTranslations.Strife, DelphiDoom.Palette.GammaTables,
  DelphiDoom.Palette.ColormapPreparer, DelphiDoom.Palette.LightTables,
  DelphiDoom.Palette.TranslationNames, DelphiDoom.Palette.PrecalcTables,
  DelphiDoom.Palette.BufferFixer, DelphiDoom.Palette.Unpacker;

{ TPaletteFactory }

class function TPaletteFactory.CreateColorMatcher: IColorMatcher;
begin
  Result := TColorMatcher.Create;
end;

class function TPaletteFactory.CreatePaletteBuilder(const AMatcher: IColorMatcher;
  const AProfile: TPaletteProfile): IPaletteBuilder;
begin
  Result := TPaletteBuilder.Create(AMatcher, AProfile);
end;

class function TPaletteFactory.CreateTranslationBuilder(const AMatcher: IColorMatcher): ITranslationBuilder;
begin
  Result := TTranslationBuilder.Create(AMatcher);
end;

class function TPaletteFactory.CreateDoomPlayerTranslations: IPlayerTranslations;
begin
  Result := TDoomPlayerTranslations.Create;
end;

class function TPaletteFactory.CreateHereticPlayerTranslations: IPlayerTranslations;
begin
  Result := THereticPlayerTranslations.Create;
end;

class function TPaletteFactory.CreateStrifePlayerTranslations: IPlayerTranslations;
begin
  Result := TStrifePlayerTranslations.Create;
end;

class function TPaletteFactory.CreateGammaTables: IGammaTables;
begin
  Result := TGammaTables.Create;
end;

class function TPaletteFactory.CreateColormapPreparer: IColormapPreparer;
begin
  Result := TColormapPreparer.Create;
end;

class function TPaletteFactory.CreateLightTableCalculator: ILightTableCalculator;
begin
  Result := TLightTableCalculator.Create;
end;

class function TPaletteFactory.CreateTranslationNames: ITranslationNames;
begin
  Result := TTranslationNames.Create;
end;

class function TPaletteFactory.CreatePrecalcTables: IPrecalcTables;
begin
  Result := TPrecalcTables.Create;
end;

class function TPaletteFactory.CreateBufferFixer: IPaletteBufferFixer;
begin
  Result := TPaletteBufferFixer.Create;
end;

class function TPaletteFactory.CreatePaletteUnpacker(const AConverter: IPaletteConverter): IPaletteUnpacker;
begin
  Result := TPaletteUnpacker.Create(AConverter);
end;

end.
