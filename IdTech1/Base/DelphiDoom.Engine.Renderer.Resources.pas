{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the caches and tables of the software renderer         }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.Resources;

{$I Doom32.inc}

interface

uses
  DelphiDoom.DynLights.Intf,
  DelphiDoom.Engine.Renderer.Resources.Intf;

type
  /// <summary>
  ///   IEngineRendererResources of the software renderer: the text of the branches without OPENGL of
  ///   R_Init, R_ShutDown, R_InitTextures, R_ChangeColormap and of the cache commands of r_hires
  /// </summary>
  TEngineRendererResources = class(TInterfacedObject, IEngineRendererResources)
  public
    /// <summary>The 32 bit cache and the tables of fake 3D</summary>
    procedure InitCaches;
    /// <summary>TRendererTrans8.R_InitTransparency8Tables</summary>
    procedure InitTransparencyTables;
    /// <summary>Voxels, wall and flat caches, -renderparallel, depth and Z buffers, dynamic lights</summary>
    procedure InitDrawingCaches(const ADynLights: IDynLightRenderCache);
    /// <summary>The light texture, fake 3D and the 32 bit cache</summary>
    procedure ShutDownCaches;
    /// <summary>TRendererTrans8.R_FreeTransparency8Tables</summary>
    procedure ShutDownTransparencyTables;
    /// <summary>The wall and flat caches</summary>
    procedure ShutDownDrawingCaches;
    /// <summary>Voxels, depth and Z buffers, dynamic lights</summary>
    procedure ShutDownBuffers(const ADynLights: IDynLightRenderCache);
    /// <summary>TRendererFixedColumns.R_InitFixedColumn</summary>
    procedure InitColumnTables;
    /// <summary>The drawing routines, the 64 bit palette and the hi res tables</summary>
    procedure ColormapChanged;
    /// <summary>TRendererCacheFlats.R_ResetDS32Cache</summary>
    procedure ResetFlatCache;
    /// <summary>TRendererCacheMain.R_Reset32Cache</summary>
    procedure ResetTextureCache;
    /// <summary>TRendererCacheMain.R_Clear32Cache</summary>
    procedure ClearTextureCache;
    /// <summary>The lump in the zone, the 32 bit cache of the flat (R_ReadDS32Cache), then PU_CACHE</summary>
    procedure PrecacheFlat(const AFlat, ALump: Integer);
    /// <summary>dc_mod and dc_texturemod of the columns to 0</summary>
    procedure BeforePrecacheTextures;
    /// <summary>TRendererCacheWalls.R_Precache32bittexture</summary>
    procedure PrecacheTexture(const ATexture: Integer);
    /// <summary>The fixed columns, the 3D floors and the slopes</summary>
    procedure SetupLevelTables;
  end;

implementation

uses
  DelphiDoom.Engine.Renderer.Parallel,
  DelphiDoom.Text.ConsolePrinter,
  i_system,
  r_3dfloors,
  r_cache_flats,
  r_cache_main,
  r_cache_walls,
  r_column,
  r_depthbuffer,
  r_dynlights,
  r_fake3d,
  r_flat32,
  r_flat8,
  r_hires,
  r_main,
  r_patch,
  r_slopes,
  r_softlights,
  r_trans8,
  r_voxels,
  r_wall32,
  r_wall8,
  r_zbuffer,
  w_wad,
  z_zone;

{ TEngineRendererResources }

procedure TEngineRendererResources.InitCaches;
begin
  TConsolePrinter.Printf('R_Init32Cache'#13#10);
  TRendererCacheMain.R_Init32Cache;
  TConsolePrinter.Printf('R_InitFake3D'#13#10);
  TRendererFake3D.R_InitFake3D;
end;

procedure TEngineRendererResources.InitTransparencyTables;
begin
  TConsolePrinter.Printf('R_InitTransparency8Tables'#13#10);
  TRendererTrans8.R_InitTransparency8Tables;
end;

procedure TEngineRendererResources.InitDrawingCaches(const ADynLights: IDynLightRenderCache);
begin
  TConsolePrinter.Printf('R_InitVoxels'#13#10);
  TRendererVoxels.R_InitVoxels;
  TConsolePrinter.Printf('R_InitWallsCache8'#13#10);
  TRendererWall8.R_InitWallsCache8;
  TConsolePrinter.Printf('R_InitWallsCache32'#13#10);
  TRendererWall32.R_InitWallsCache32;
  TConsolePrinter.Printf('R_InitFlatsCache8'#13#10);
  TRendererFlats8.R_InitFlatsCache8;
  TConsolePrinter.Printf('R_InitFlatsCache32'#13#10);
  TRendererFlats32.R_InitFlatsCache32;
  // issue #269: -renderparallel N, off without the option (no line on stdout then)
  TEngineRendererParallel.ConfigureFromCommandLine;
  TConsolePrinter.Printf('R_InitDepthBuffer'#13#10); // JVAL: 3d Floors
  TRendererDepthBuffer.R_InitDepthBuffer;
  TConsolePrinter.Printf('R_InitZBuffer'#13#10); // JVAL: version 205
  TRendererZBuffer.R_InitZBuffer;
  TConsolePrinter.Printf('R_InitDynamicLights'#13#10);
  if not Assigned(ADynLights) then
    I_Error('R_InitDynamicLights(): the dynamic lights are not configured (ComposeEngine was not called)');
  if ADynLights.Load(TRendererDynLights.gldefs_as_lightdef) then
    TRendererDynLights.lightdeflumppresent := true;
end;

procedure TEngineRendererResources.ShutDownCaches;
begin
  TConsolePrinter.Printf(#13#10 + 'R_ShutDownLightTexture');
  TRendererSoftLights.R_ShutDownLightTexture;
  TConsolePrinter.Printf(#13#10 + 'R_ShutDownFake3D');
  TRendererFake3D.R_ShutDownFake3D;
  TConsolePrinter.Printf(#13#10 + 'R_ShutDown32Cache');
  TRendererCacheMain.R_ShutDown32Cache;
end;

procedure TEngineRendererResources.ShutDownTransparencyTables;
begin
  TConsolePrinter.Printf(#13#10 + 'R_FreeTransparency8Tables');
  TRendererTrans8.R_FreeTransparency8Tables;
end;

procedure TEngineRendererResources.ShutDownDrawingCaches;
begin
  TConsolePrinter.Printf(#13#10 + 'R_ShutDownWallsCache8');
  TRendererWall8.R_ShutDownWallsCache8;
  TConsolePrinter.Printf(#13#10 + 'R_ShutDownWallsCache32');
  TRendererWall32.R_ShutDownWallsCache32;
  TConsolePrinter.Printf(#13#10 + 'R_ShutDownFlatsCache8');
  TRendererFlats8.R_ShutDownFlatsCache8;
  TConsolePrinter.Printf(#13#10 + 'R_ShutDownFlatsCache32');
  TRendererFlats32.R_ShutDownFlatsCache32;
end;

procedure TEngineRendererResources.ShutDownBuffers(const ADynLights: IDynLightRenderCache);
begin
  TConsolePrinter.Printf(#13#10 + 'R_VoxelsDone');
  TRendererVoxels.R_VoxelsDone;
  TConsolePrinter.Printf(#13#10 + 'R_ShutDownDepthBuffer'); // JVAL: 3d Floors
  TRendererDepthBuffer.R_ShutDownDepthBuffer;
  TConsolePrinter.Printf(#13#10 + 'R_ShutDownZBuffer'); // JVAL: version 205
  TRendererZBuffer.R_ShutDownZBuffer;
  TConsolePrinter.Printf(#13#10 + 'R_DynamicLightsDone');
  if Assigned(ADynLights) then
    ADynLights.Clear;
  TRendererDynLights.R_FreeDynamicLightItems;
end;

procedure TEngineRendererResources.InitColumnTables;
begin
  TRendererFixedColumns.R_InitFixedColumn;
end;

procedure TEngineRendererResources.ColormapChanged;
begin
  TRendererMain.R_SetRenderingFunctions;
  TRendererMain.R_SetPalette64;
  if TSystemRoutines.usemultithread then
    TRendererHires.R_CalcHiResTables_MultiThread
  else
    TRendererHires.R_CalcHiResTables_SingleThread;
end;

procedure TEngineRendererResources.ResetFlatCache;
begin
  TRendererCacheFlats.R_ResetDS32Cache;
end;

procedure TEngineRendererResources.ResetTextureCache;
begin
  TRendererCacheMain.R_Reset32Cache;
end;

procedure TEngineRendererResources.ClearTextureCache;
begin
  TRendererCacheMain.R_Clear32Cache;
end;

procedure TEngineRendererResources.PrecacheFlat(const AFlat, ALump: Integer);
var
  LFlat: Pointer;
begin
  LFlat := TWadRoutines.W_CacheLumpNum(ALump, PU_STATIC);
  TRendererCacheFlats.R_ReadDS32Cache(AFlat);
  TZoneRoutines.Z_ChangeTag(LFlat, PU_CACHE);
end;

procedure TEngineRendererResources.BeforePrecacheTextures;
begin
  TRendererColumnDrawers.dc_mod := 0;
  TRendererColumnDrawers.dc_texturemod := 0;
end;

procedure TEngineRendererResources.PrecacheTexture(const ATexture: Integer);
begin
  TRendererCacheWalls.R_Precache32bittexture(ATexture);
end;

procedure TEngineRendererResources.SetupLevelTables;
begin
  TRendererFixedColumns.R_InitFixedColumn;
  TRenderer3dFloors.maxvisplane3d := -1;  // JVAL: 3d Floors
  TRendererSlopes.maxvisslope := -1;  // JVAL: Slopes
end;

end.