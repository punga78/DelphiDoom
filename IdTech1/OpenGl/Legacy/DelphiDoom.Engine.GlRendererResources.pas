{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the caches and tables of the OpenGL renderer           }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.GlRendererResources;

{$I Doom32.inc}

interface

uses
  DelphiDoom.DynLights.Intf,
  DelphiDoom.Engine.Renderer.Resources.Intf;

type
  /// <summary>
  ///   IEngineRendererResources of the OpenGL renderer: the text of the branches with OPENGL of
  ///   R_ShutDown and R_CmdUseExternalTextures; it has no other cache of the software renderer
  /// </summary>
  TEngineGlRendererResources = class(TInterfacedObject, IEngineRendererResources)
  public
    /// <summary>Nothing</summary>
    procedure InitCaches;
    /// <summary>Nothing</summary>
    procedure InitTransparencyTables;
    /// <summary>Nothing</summary>
    procedure InitDrawingCaches(const ADynLights: IDynLightRenderCache);
    /// <summary>Nothing</summary>
    procedure ShutDownCaches;
    /// <summary>Nothing</summary>
    procedure ShutDownTransparencyTables;
    /// <summary>Nothing</summary>
    procedure ShutDownDrawingCaches;
    /// <summary>TGlRenderRoutines.R_ShutDownOpenGL</summary>
    procedure ShutDownBuffers(const ADynLights: IDynLightRenderCache);
    /// <summary>Nothing</summary>
    procedure InitColumnTables;
    /// <summary>Nothing</summary>
    procedure ColormapChanged;
    /// <summary>Nothing</summary>
    procedure ResetFlatCache;
    /// <summary>Nothing</summary>
    procedure ResetTextureCache;
    /// <summary>TGlTextureRoutines.gld_ClearTextureMemory</summary>
    procedure ClearTextureCache;
    /// <summary>The lump in the zone with PU_CACHE (the texture is made when it is drawn)</summary>
    procedure PrecacheFlat(const AFlat, ALump: Integer);
    /// <summary>Nothing</summary>
    procedure BeforePrecacheTextures;
    /// <summary>Nothing</summary>
    procedure PrecacheTexture(const ATexture: Integer);
    /// <summary>Nothing</summary>
    procedure SetupLevelTables;
  end;

implementation

uses
  DelphiDoom.Text.ConsolePrinter,
  gl_render,
  gl_tex,
  w_wad,
  z_zone;

{ TEngineGlRendererResources }

procedure TEngineGlRendererResources.InitCaches;
begin
  // nothing: the software renderer only
end;

procedure TEngineGlRendererResources.InitTransparencyTables;
begin
  // nothing
end;

procedure TEngineGlRendererResources.InitDrawingCaches(const ADynLights: IDynLightRenderCache);
begin
  // nothing: gl_render loads the dynamic lights itself
end;

procedure TEngineGlRendererResources.ShutDownCaches;
begin
  // nothing
end;

procedure TEngineGlRendererResources.ShutDownTransparencyTables;
begin
  // nothing
end;

procedure TEngineGlRendererResources.ShutDownDrawingCaches;
begin
  // nothing
end;

procedure TEngineGlRendererResources.ShutDownBuffers(const ADynLights: IDynLightRenderCache);
begin
  TConsolePrinter.Printf(#13#10 + 'R_ShutDownOpenGL');
  TGlRenderRoutines.R_ShutDownOpenGL;
end;

procedure TEngineGlRendererResources.InitColumnTables;
begin
  // nothing
end;

procedure TEngineGlRendererResources.ColormapChanged;
begin
  // nothing
end;

procedure TEngineGlRendererResources.ResetFlatCache;
begin
  // nothing
end;

procedure TEngineGlRendererResources.ResetTextureCache;
begin
  // nothing
end;

procedure TEngineGlRendererResources.ClearTextureCache;
begin
  TGlTextureRoutines.gld_ClearTextureMemory;
end;

procedure TEngineGlRendererResources.PrecacheFlat(const AFlat, ALump: Integer);
begin
  TWadRoutines.W_CacheLumpNum(ALump, PU_CACHE);
end;

procedure TEngineGlRendererResources.BeforePrecacheTextures;
begin
  // nothing: the columns of the software renderer only
end;

procedure TEngineGlRendererResources.PrecacheTexture(const ATexture: Integer);
begin
  // nothing: no 32 bit cache of the walls
end;

procedure TEngineGlRendererResources.SetupLevelTables;
begin
  // nothing: no fixed columns, 3D floors or slopes of the software renderer
end;

end.