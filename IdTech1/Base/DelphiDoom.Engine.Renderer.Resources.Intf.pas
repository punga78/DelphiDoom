{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the caches and tables of the renderer of the program   }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.Resources.Intf;

{$I Doom32.inc}

interface

uses
  DelphiDoom.DynLights.Intf;

type
  /// <summary>
  ///   The caches and tables that only one renderer has (issue #252, slice 3): R_Init and R_ShutDown of
  ///   r_main, the textures and colormaps of r_data and the console commands of r_hires that empty a
  ///   cache. Cold: never per frame, column or span
  /// </summary>
  IEngineRendererResources = interface
    ['{5F3A9D28-6C47-4B1E-9E05-D4A2B8C71F63}']
    /// <summary>The first part of R_Init, before R_InitAspect</summary>
    procedure InitCaches;
    /// <summary>The translucency tables (R_Init, after the translations)</summary>
    procedure InitTransparencyTables;
    /// <summary>The last part of R_Init: voxels, caches, buffers and dynamic lights</summary>
    procedure InitDrawingCaches(const ADynLights: IDynLightRenderCache);
    /// <summary>The first part of R_ShutDown, after the light boost tables</summary>
    procedure ShutDownCaches;
    /// <summary>The translucency tables (R_ShutDown)</summary>
    procedure ShutDownTransparencyTables;
    /// <summary>The caches of the walls and of the flats (R_ShutDown)</summary>
    procedure ShutDownDrawingCaches;
    /// <summary>The last part of R_ShutDown; ADynLights can be nil</summary>
    procedure ShutDownBuffers(const ADynLights: IDynLightRenderCache);
    /// <summary>The columns of the textures, before R_InitTextures reads them</summary>
    procedure InitColumnTables;
    /// <summary>What a new COLORMAP asks to rebuild (R_ChangeColormap, Hexen)</summary>
    procedure ColormapChanged;
    /// <summary>After the command extremeflatfiltering has changed the option</summary>
    procedure ResetFlatCache;
    /// <summary>After the command 32bittexturepaletteeffects has changed the option</summary>
    procedure ResetTextureCache;
    /// <summary>After the command useexternaltextures has changed the option</summary>
    procedure ClearTextureCache;
  end;

implementation

end.
