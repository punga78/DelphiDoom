{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - types of the variables that depend on the renderer    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Configuration.Locations.Types;

{$I Doom32.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Engine.Configuration.Defs.Types;

type
  /// <summary>The variable of one row of the table of the options that has none in m_defs</summary>
  TEngineConfigurationLocation = record
    /// <summary>The name of the row, as written in the table defaults of m_defs</summary>
    Name: string;
    /// <summary>The variable that the row reads and writes, of the type that the row declares</summary>
    Location: Pointer;
    /// <summary>The kind of the variable, from the type of the field that gave it (issue #273)</summary>
    Kind: ttype_t;
  end;

  /// <summary>
  ///   The variables of the rows of the software renderer (issue #252). In the software programs they are the
  ///   variables of the renderer; in the OpenGL programs they are kept only for the file
  /// </summary>
  TEngineSoftwareOptionLocations = record
    /// <summary>Row soft_screenwidth</summary>
    ScreenWidth: PInteger;
    /// <summary>Row soft_screenheight</summary>
    ScreenHeight: PInteger;
    /// <summary>Row soft_fullscreen (soft_fullscreen of doomdef, declared in both programs)</summary>
    FullScreen: PInteger;
    /// <summary>Row soft_windowxpos</summary>
    WindowXPos: PInteger;
    /// <summary>Row soft_windowypos</summary>
    WindowYPos: PInteger;
    /// <summary>Row fixstallhack</summary>
    FixStallHack: PBoolean;
    /// <summary>Row usefake3d</summary>
    UseFake3d: PBoolean;
    /// <summary>Row optimizedthingsrendering</summary>
    OptimizedThingsRendering: PBoolean;
    /// <summary>Row precisescalefromglobalangle</summary>
    PreciseScaleFromGlobalAngle: PBoolean;
    /// <summary>Row r_uselightmaps</summary>
    UseLightmaps: PBoolean;
    /// <summary>Row r_lightmaponmasked</summary>
    LightmapOnMasked: PBoolean;
    /// <summary>Row r_lightmapfadeoutfunc</summary>
    LightmapFadeoutFunction: PInteger;
    /// <summary>Row r_lightmaponemitters</summary>
    LightmapOnEmitters: PBoolean;
    /// <summary>Row lightmapcolorintensity</summary>
    LightmapColorIntensity: PInteger;
    /// <summary>Row lightwidthfactor</summary>
    LightWidthFactor: PInteger;
    /// <summary>Row r_blitmultiplier</summary>
    BlitMultiplier: PInteger;
    /// <summary>Row preciseslopedrawing</summary>
    PreciseSlopeDrawing: PBoolean;
    /// <summary>Row r_drawvoxels</summary>
    DrawVoxels: PBoolean;
    /// <summary>Row r_voxellightmapaccuracy</summary>
    VoxelLightmapAccuracy: PInteger;
    /// <summary>Row showfullhdlogo</summary>
    ShowFullHdLogo: PBoolean;
    /// <summary>Row force_numwallrenderingthreads_8bit</summary>
    ForceWallRenderingThreads8Bit: PInteger;
    /// <summary>Row force_numwallrenderingthreads_32bit</summary>
    ForceWallRenderingThreads32Bit: PInteger;
  end;

  /// <summary>
  ///   The variables of the rows of the OpenGL renderer (issue #252). In the OpenGL programs they are the
  ///   variables of the renderer; in the software programs they are kept only for the file
  /// </summary>
  TEngineGlOptionLocations = record
    /// <summary>Row gl_screenwidth</summary>
    ScreenWidth: PInteger;
    /// <summary>Row gl_screenheight</summary>
    ScreenHeight: PInteger;
    /// <summary>Row gl_fullscreen (gl_fullscreen of doomdef, declared in both programs)</summary>
    FullScreen: PBoolean;
    /// <summary>Row gl_windowxpos</summary>
    WindowXPos: PInteger;
    /// <summary>Row gl_windowypos</summary>
    WindowYPos: PInteger;
    /// <summary>Row default_transparent_filter_percent</summary>
    TransparentFilterPercent: PInteger;
    /// <summary>Row use_fog</summary>
    UseFog: PBoolean;
    /// <summary>Rows fog_density and white_fog_density (the same variable: a defect of the old table, kept)</summary>
    FogDensity: PInteger;
    /// <summary>Row use_white_fog</summary>
    UseWhiteFog: PBoolean;
    /// <summary>Row gl_nearclip</summary>
    NearClip: PInteger;
    /// <summary>Row gl_tex_filter</summary>
    TextureFilter: PString;
    /// <summary>Row gl_texture_filter_anisotropic</summary>
    TextureFilterAnisotropic: PBoolean;
    /// <summary>Row gl_renderwireframe</summary>
    RenderWireframe: PBoolean;
    /// <summary>Row gl_no_glfinish_hack</summary>
    NoGlFinishHack: PBoolean;
    /// <summary>Row gl_old_ripple_effect</summary>
    OldRippleEffect: PBoolean;
    /// <summary>Row gl_drawsky</summary>
    DrawSky: PBoolean;
    /// <summary>Row gl_stencilsky</summary>
    StencilSky: PBoolean;
    /// <summary>Row gl_drawmodels</summary>
    DrawModels: PBoolean;
    /// <summary>Row gl_smoothmodelmovement</summary>
    SmoothModelMovement: PBoolean;
    /// <summary>Row gl_precachemodeltextures</summary>
    PrecacheModelTextures: PBoolean;
    /// <summary>Row gl_uselightmaps</summary>
    UseLightmaps: PBoolean;
    /// <summary>Row gl_drawshadows</summary>
    DrawShadows: PBoolean;
    /// <summary>Row gl_screensync</summary>
    ScreenSync: PBoolean;
    /// <summary>Row gl_linear_hud</summary>
    LinearHud: PBoolean;
    /// <summary>Row gl_add_all_lines</summary>
    AddAllLines: PBoolean;
    /// <summary>Row gl_drawvoxels</summary>
    DrawVoxels: PBoolean;
    /// <summary>Row vx_maxoptimizerpasscount</summary>
    VoxelMaxOptimizerPassCount: PInteger;
  end;

  /// <summary>
  ///   The variables of the rows that both renderers read, each one from a variable of its own (issue #252):
  ///   the renderer of the program gives them
  /// </summary>
  TEngineSharedOptionLocations = record
    /// <summary>Row r_fakecontrast</summary>
    FakeContrast: PBoolean;
    /// <summary>Row r_generatespritesfromvoxels</summary>
    GenerateSpritesFromVoxels: PBoolean;
  end;

  /// <summary>A row without a variable, or a variable without a row to take it</summary>
  EEngineConfigurationException = class(Exception);

implementation

end.
