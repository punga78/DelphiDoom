//------------------------------------------------------------------------------
//
//  DelphiDoom: Engine - the cleaning of the OpenGL renderer
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit DelphiDoom.Engine.GlShutdown;

interface

uses
  DelphiDoom.DynLights.Intf;

type
  /// <summary>
  ///   What the OpenGL renderer frees when a level ends and when the program ends (it was gld_FreeSectorLists,
  ///   gld_CleanMemory and R_ShutDownOpenGL of gl_render.pas)
  /// </summary>
  /// <remarks>
  ///   Static methods, cold path (once per level and once per run): nothing is held here, the loops of the
  ///   sectors are the ones of gl_render and the lists belong to OpenGL
  /// </remarks>
  TEngineGlShutdown = class sealed
  strict private
    class procedure FreeSectorLists; static;
  public
    /// <summary>Deletes the display lists of the sectors and the textures of flats, walls, patches and models</summary>
    class procedure CleanMemory; static;
    /// <summary>Gives back everything the renderer holds, if the OpenGL context exists</summary>
    /// <param name="ADynamicLights">The cache of the dynamic lights of the level; nil if there is none</param>
    class procedure ShutDown(const ADynamicLights: IDynLightRenderCache); static;
  end;

implementation

uses
  dglOpenGL,
  gl_ambient,
  gl_automap,
  gl_clipper,
  gl_defs,
  gl_lightmaps,
  gl_main,
  gl_models,
  gl_render,
  gl_shadows,
  gl_sky,
  gl_tex,
  gl_voxels,
  p_setup,
  r_dynlights;

{ TEngineGlShutdown }

class procedure TEngineGlShutdown.FreeSectorLists;
var
  LI: integer;
begin
  for LI := 0 to TSetupBaseRoutines.numsectors - 1 do
    if (TGlRenderRoutines.sectorloops[LI].list <> 0) and (TGlRenderRoutines.sectorloops[LI].list <> GL_BAD_LIST) then
      glDeleteLists(TGlRenderRoutines.sectorloops[LI].list, 1);
end;

class procedure TEngineGlShutdown.CleanMemory;
begin
  FreeSectorLists;
  TGlTextureRoutines.gld_CleanTextures;
  TGlTextureRoutines.gld_CleanPatchTextures;
  TGlModelRoutines.gld_CleanModelTextures;
end;

class procedure TEngineGlShutdown.ShutDown(const ADynamicLights: IDynLightRenderCache);
begin
  if TGlMainRoutines.GL_Initialized then
  begin
    TGlSkyRoutines.gld_SkyDone;
    if Assigned(ADynamicLights) then
      ADynamicLights.Clear;
    TRendererDynLights.R_FreeDynamicLightItems;
    TGlShadowRoutines.gld_DynamicShadowsDone;
    TGlModelRoutines.gld_ModelsDone;
    TGlVoxelRoutines.gld_VoxelsDone;
    TGlLightmapRoutines.gld_LightmapDone;
    TGlClipperRoutines.gld_ClipperDone;
    TGlAmbientRoutines.gld_AmbientDone;
    TGlAutomapRoutines.gld_ShutDownAutomap;
  end;
end;

end.
