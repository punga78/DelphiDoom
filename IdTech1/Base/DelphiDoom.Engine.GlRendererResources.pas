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
  end;

implementation

uses
  DelphiDoom.Text.ConsolePrinter,
  gl_render,
  gl_tex;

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

end.
