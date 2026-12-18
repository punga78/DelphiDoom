{******************************************************************************}
{                                                                              }
{  DelphiDoom: map file library - the BSP of Quake III Arena: factory          }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software). Copyright (C)   }
{  1999-2005 Id Software, Inc. This unit is derived from the Quake III Arena   }
{  source code and is therefore available under the GNU General Public         }
{  License, version 2 or (at your option) any later version.                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.MapFile.Bsp.Factory;

interface

uses
  DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.MapFile.Bsp.Intf;

type
  /// <summary>The only place that knows the classes of the BSP reader</summary>
  TBspFactory = class
  public
    /// <summary>A reader; the file system is only needed to read files by name</summary>
    class function CreateReader(const AFileSystem: IIdLibFileSystem = nil): IBspReader; static;
    /// <summary>Creates the checker of the references between the lumps of a file.</summary>
    class function CreateValidator: IBspValidator; static;
    /// <summary>
    ///   The loader of the patches as the engine uses it: r_subdivisions 4, stitching on
    ///   (PATCH_STITCHING is defined in tr_local.h) and an overbright shift of 1
    ///   (r_mapOverBrightBits 2, overbrightBits 1)
    /// </summary>
    class function CreatePatchLoader(const AColorShift: Integer = 1;
      const ASubdivisions: Single = 4.0; const AStitch: Boolean = True): IBspPatchLoader; static;
    /// <summary>Creates the stitcher of patch grids, on top of the grid editor of MathCore.</summary>
    class function CreatePatchStitcher: IBspPatchStitcher; static;
    /// <summary>
    ///   Creates the fixer that gives the shared vertices of the grids of a LOD group the same error.
    /// </summary>
    class function CreateLodFixer: IBspLodFixer; static;
    /// <summary>R_LoadLightmaps without the textures: the images as bytes</summary>
    class function CreateLightmapLoader: IBspLightmapLoader; static;
    /// <summary>R_LoadLightGrid; the log (may be nil) gets the "light grid mismatch" warning</summary>
    class function CreateLightGridLoader(const ALog: IIdLibLog = nil): IBspLightGridLoader; static;
    /// <summary>R_LoadNodesAndLeafs and R_SetParent</summary>
    class function CreateTreeLoader: IBspTreeLoader; static;
    /// <summary>
    ///   ParseFace; the colour shift is r_mapOverBrightBits - overbrightBits (1 by default); the
    ///   log (may be nil) gets the MAX_FACE_POINTS warning
    /// </summary>
    class function CreateFaceLoader(const AColorShift: Integer = 1; const ALog: IIdLibLog = nil): IBspFaceLoader; static;
    /// <summary>ParseTriSurf</summary>
    class function CreateTriangleLoader(const AColorShift: Integer = 1): IBspTriangleLoader; static;
    /// <summary>ParseFlare</summary>
    class function CreateFlareLoader: IBspFlareLoader; static;
    /// <summary>R_LoadVisibility</summary>
    class function CreateVisibilityLoader: IBspVisibilityLoader; static;
    /// <summary>The writer; the file system is only needed to write files by name</summary>
    class function CreateWriter(const AFileSystem: IIdLibFileSystem = nil): IBspWriter; static;
  end;

implementation

uses
  DelphiDoom.MapFile.Bsp.LodFixer, DelphiDoom.MapFile.Bsp.PatchLoader, DelphiDoom.MapFile.Bsp.PatchStitcher,
  DelphiDoom.MapFile.Bsp.Reader, DelphiDoom.MapFile.Bsp.Validator, DelphiDoom.MapFile.Bsp.LightmapLoader,
  DelphiDoom.MapFile.Bsp.LightGridLoader, DelphiDoom.MapFile.Bsp.TreeLoader, DelphiDoom.MapFile.Bsp.Writer,
  DelphiDoom.MapFile.Bsp.FaceLoader, DelphiDoom.MapFile.Bsp.TriangleLoader, DelphiDoom.MapFile.Bsp.FlareLoader,
  DelphiDoom.MapFile.Bsp.VisibilityLoader, DelphiDoom.MathCore.Patch.Factory;

class function TBspFactory.CreateFaceLoader(const AColorShift: Integer; const ALog: IIdLibLog): IBspFaceLoader;
begin
  Result := TBspFaceLoader.Create(AColorShift, ALog);
end;

class function TBspFactory.CreateTriangleLoader(const AColorShift: Integer): IBspTriangleLoader;
begin
  Result := TBspTriangleLoader.Create(AColorShift);
end;

class function TBspFactory.CreateFlareLoader: IBspFlareLoader;
begin
  Result := TBspFlareLoader.Create;
end;

class function TBspFactory.CreateVisibilityLoader: IBspVisibilityLoader;
begin
  Result := TBspVisibilityLoader.Create;
end;

class function TBspFactory.CreateLightmapLoader: IBspLightmapLoader;
begin
  Result := TBspLightmapLoader.Create;
end;

class function TBspFactory.CreateLightGridLoader(const ALog: IIdLibLog): IBspLightGridLoader;
begin
  Result := TBspLightGridLoader.Create(ALog);
end;

class function TBspFactory.CreateTreeLoader: IBspTreeLoader;
begin
  Result := TBspTreeLoader.Create;
end;

class function TBspFactory.CreateWriter(const AFileSystem: IIdLibFileSystem): IBspWriter;
begin
  Result := TBspFileWriter.Create(AFileSystem);
end;

class function TBspFactory.CreateReader(const AFileSystem: IIdLibFileSystem): IBspReader;
begin
  Result := TBspReader.Create(AFileSystem);
end;

class function TBspFactory.CreateValidator: IBspValidator;
begin
  Result := TBspValidator.Create;
end;

class function TBspFactory.CreatePatchStitcher: IBspPatchStitcher;
begin
  Result := TBspPatchStitcher.Create(TPatchFactory.CreateGridEditor);
end;

class function TBspFactory.CreateLodFixer: IBspLodFixer;
begin
  Result := TBspLodFixer.Create;
end;

class function TBspFactory.CreatePatchLoader(const AColorShift: Integer; const ASubdivisions: Single;
  const AStitch: Boolean): IBspPatchLoader;
var
  LStitcher: IBspPatchStitcher;
begin
  if AStitch then
    LStitcher := CreatePatchStitcher
  else
    LStitcher := nil;
  Result := TBspPatchLoader.Create(TPatchFactory.CreateSubdivider(ASubdivisions), LStitcher,
    CreateLodFixer, AColorShift);
end;

end.
