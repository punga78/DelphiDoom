{******************************************************************************}
{                                                                              }
{  DelphiDoom: renderer library - the factory: the composition root            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Renderer.Factory;

interface

uses
  DelphiDoom.Renderer.Intf, DelphiDoom.Logging.Intf, DelphiDoom.Video.Intf;

type
  /// <summary>The only place that knows the classes behind the interfaces of the renderer library</summary>
  TRendererFactory = class
  public
    /// <summary>
    /// Builds the texture column lookup over the patches of the WAD; the log receives the warnings about bad patches
    /// </summary>
    /// <param name="APatchSource">The patches of the WAD</param>
    /// <param name="ALog">Where the warnings go (only in developer mode)</param>
    class function CreateTextureLookup(const APatchSource: IRendererPatchSource;
      const ALog: ILog): IRendererTextureLookup; static;
    /// <summary>Builds the calculator of the level heights and seg lengths done at level load</summary>
    class function CreateLevelPrecalc: IRendererLevelPrecalc; static;
    /// <summary>Builds the builder of the grid of precalculated subsector per map cell</summary>
    class function CreateSubsectorGridBuilder: IRendererSubsectorGridBuilder; static;
    /// <summary>Builds the builder of the view angle to screen column tables</summary>
    class function CreateTextureMappingBuilder: IRendererTextureMappingBuilder; static;
    /// <summary>Builds the planner of the flats, textures and sprites a level uses</summary>
    class function CreatePrecachePlanner: IRendererPrecachePlanner; static;
    /// <summary>Builds the aspect measurer over the screen modes listed by the source</summary>
    /// <param name="ASource">The screen modes of the system, in its order</param>
    class function CreateMonitorAspect(const ASource: IDisplayModeSource): IRendererMonitorAspect; static;
    /// <summary>Builds the calculator of the cosine table of the fake 3D view</summary>
    class function CreateFake3DAngles: IRendererFake3DAngles; static;
    /// <summary>Builds the calculator of the tables that depend on the size of the view</summary>
    class function CreateViewTables: IRendererViewTables; static;
    /// <summary>The four sorters of the sprites and the rule that chooses between them</summary>
    class function CreateSpriteSortPolicy: IRendererSpriteSortPolicy; static;
    /// <summary>Builds the selection sorter, used for few sprites</summary>
    class function CreateSelectionSorter: IRendererSpriteSorter; static;
    /// <summary>Builds the quick sorter of the engine</summary>
    class function CreateQuickSorter: IRendererSpriteSorter; static;
    /// <summary>Builds the stable merge sorter, which keeps its own temporary buffer</summary>
    class function CreateMergeSorter: IRendererSpriteSorter; static;
    /// <summary>Builds the stable radix sorter, which keeps its own buffers</summary>
    class function CreateRadixSorter: IRendererSpriteSorter; static;
    /// <summary>Builds the selector of the PK3 images to convert to textures and flats</summary>
    class function CreatePk3NameSelector: IRendererPk3NameSelector; static;
    /// <summary>Builds the hasher of the text that names the PK3 texture cache</summary>
    class function CreatePk3TextHash: IRendererPk3TextHash; static;
    /// <summary>Builds the finder of the flat and sprite lump ranges in the WAD directory</summary>
    /// <param name="ADirectory">The lumps of the WAD</param>
    /// <param name="ALog">Where the warnings go</param>
    class function CreateLumpRanges(const ADirectory: IRendererLumpDirectory;
      const ALog: ILog): IRendererLumpRanges; static;
    /// <summary>Builds the reader of sprite lump headers for the range of sprites of the WAD</summary>
    /// <param name="ADirectory">The lumps of the WAD</param>
    /// <param name="AHeaders">The headers of the sprite lumps</param>
    class function CreateSpriteTableBuilder(const ADirectory: IRendererLumpDirectory;
      const AHeaders: IRendererSpriteHeaders): IRendererSpriteTableBuilder; static;
    /// <summary>Builds the builder of sprite definitions (frames and rotations) from the sprite lumps</summary>
    /// <param name="ASource">The sprite lumps of the WAD</param>
    /// <param name="ALog">Where the warnings go</param>
    class function CreateSpriteDefs(const ASource: IRendererSpriteSource;
      const ALog: ILog): IRendererSpriteDefs; static;
  end;

implementation

uses
  DelphiDoom.Renderer.TextureLookup, DelphiDoom.Renderer.LevelPrecalc,
  DelphiDoom.Renderer.SpriteDefs, DelphiDoom.Renderer.SubsectorGrid, DelphiDoom.Renderer.LumpRanges,
  DelphiDoom.Renderer.SpriteTable, DelphiDoom.Renderer.TextureMapping,
  DelphiDoom.Renderer.PrecachePlan, DelphiDoom.Renderer.Pk3NameSelector,
  DelphiDoom.Renderer.Pk3TextHash, DelphiDoom.Renderer.MonitorAspect,
  DelphiDoom.Renderer.Fake3DAngles, DelphiDoom.Renderer.ViewTables,
  DelphiDoom.Renderer.SelectionSorter, DelphiDoom.Renderer.QuickSorter,
  DelphiDoom.Renderer.MergeSorter, DelphiDoom.Renderer.RadixSorter,
  DelphiDoom.Renderer.SpriteSortPolicy;

{ TRendererFactory }

class function TRendererFactory.CreateSubsectorGridBuilder: IRendererSubsectorGridBuilder;
begin
  Result := TRendererSubsectorGridBuilder.Create;
end;

class function TRendererFactory.CreateMonitorAspect(
  const ASource: IDisplayModeSource): IRendererMonitorAspect;
begin
  Result := TRendererMonitorAspect.Create(ASource);
end;

class function TRendererFactory.CreateSelectionSorter: IRendererSpriteSorter;
begin
  Result := TRendererSelectionSorter.Create;
end;

class function TRendererFactory.CreateQuickSorter: IRendererSpriteSorter;
begin
  Result := TRendererQuickSorter.Create;
end;

class function TRendererFactory.CreateMergeSorter: IRendererSpriteSorter;
begin
  Result := TRendererMergeSorter.Create;
end;

class function TRendererFactory.CreateRadixSorter: IRendererSpriteSorter;
begin
  Result := TRendererRadixSorter.Create;
end;

class function TRendererFactory.CreateSpriteSortPolicy: IRendererSpriteSortPolicy;
begin
  Result := TRendererSpriteSortPolicy.Create(CreateSelectionSorter, CreateQuickSorter,
    CreateMergeSorter, CreateRadixSorter);
end;

class function TRendererFactory.CreateViewTables: IRendererViewTables;
begin
  Result := TRendererViewTables.Create;
end;

class function TRendererFactory.CreateFake3DAngles: IRendererFake3DAngles;
begin
  Result := TRendererFake3DAngles.Create;
end;

class function TRendererFactory.CreatePk3NameSelector: IRendererPk3NameSelector;
begin
  Result := TRendererPk3NameSelector.Create;
end;

class function TRendererFactory.CreatePk3TextHash: IRendererPk3TextHash;
begin
  Result := TRendererPk3TextHash.Create;
end;

class function TRendererFactory.CreatePrecachePlanner: IRendererPrecachePlanner;
begin
  Result := TRendererPrecachePlanner.Create;
end;

class function TRendererFactory.CreateTextureMappingBuilder: IRendererTextureMappingBuilder;
begin
  Result := TRendererTextureMappingBuilder.Create;
end;

class function TRendererFactory.CreateLumpRanges(const ADirectory: IRendererLumpDirectory;
  const ALog: ILog): IRendererLumpRanges;
begin
  Result := TRendererLumpRanges.Create(ADirectory, ALog);
end;

class function TRendererFactory.CreateSpriteTableBuilder(
  const ADirectory: IRendererLumpDirectory;
  const AHeaders: IRendererSpriteHeaders): IRendererSpriteTableBuilder;
begin
  Result := TRendererSpriteTableBuilder.Create(ADirectory, AHeaders);
end;

class function TRendererFactory.CreateSpriteDefs(const ASource: IRendererSpriteSource;
  const ALog: ILog): IRendererSpriteDefs;
begin
  Result := TRendererSpriteDefs.Create(ASource, ALog);
end;

class function TRendererFactory.CreateTextureLookup(const APatchSource: IRendererPatchSource;
  const ALog: ILog): IRendererTextureLookup;
begin
  Result := TRendererTextureLookup.Create(APatchSource, ALog);
end;

class function TRendererFactory.CreateLevelPrecalc: IRendererLevelPrecalc;
begin
  Result := TRendererLevelPrecalc.Create;
end;

end.
