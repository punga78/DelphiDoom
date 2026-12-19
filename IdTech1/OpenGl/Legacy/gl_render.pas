//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit gl_render;

{$I Doom32.inc}

interface

uses
  Windows,
  d_delphi,
  dglOpenGL,
  d_player,
  gl_defs,
  gl_types,
  r_defs,
  r_visplanes,
  m_fixed,
  DelphiDoom.DynLights.Intf,
  DelphiDoom.GlLevel.Types,
  DelphiDoom.GlLevel.Intf,
  DelphiDoom.GlScene.Types,
  DelphiDoom.GlScene.DrawList,
  DelphiDoom.Engine.GlScene.Types,
  DelphiDoom.Engine.GlScene.FlatCollector,
  DelphiDoom.Engine.GlScene.WallCollector,
  DelphiDoom.Engine.GlScene.WallPainter,
  DelphiDoom.Engine.GlScene.FlatPainter,
  DelphiDoom.Engine.GlScene.SpritePainter,
  DelphiDoom.Engine.GlScene.LightSorter,
  DelphiDoom.Engine.GlScene.LightPainter,
  DelphiDoom.Engine.GlScene.SceneDrawer,
  DelphiDoom.Engine.GlScene.SpriteCollector,
  DelphiDoom.Engine.GlInitializer,
  DelphiDoom.Engine.GlScene.Frame,
  DelphiDoom.Engine.GlLevel.Preprocessor;

//==============================================================================
//
// gld_SceneItemSizes
//
// The sizes of the records of a wall, a flat and a sprite of gl_render: the composition
// root creates the draw list (IdTech1\GlScene) for them
//
//==============================================================================
function gld_SceneItemSizes: TGlSceneItemSizes;

//==============================================================================
//
// gld_ConfigureDrawList
//
// The walls, flats and sprites of a frame (IdTech1\GlScene): the composition root gives the
// list here and gl_render owns it from then on. Without it the level stops with I_Error
//
//==============================================================================
procedure gld_ConfigureDrawList(const ADrawList: TGlSceneDrawList);

//==============================================================================
//
// gld_SceneDrawList
//
// The draw list given with gld_ConfigureDrawList: the composition root gives it to the
// classes that collect the scene
//
//==============================================================================
function gld_SceneDrawList: TGlSceneDrawList;

//==============================================================================
//
// gld_LightTable
//
// The light table of the renderer (gamma, light level), for the classes that collect the scene
//
//==============================================================================
function gld_LightTable: PGlSceneLightTable;

//==============================================================================
//
// gld_ConfigureFlatCollector
//
// The class that collects the flats of a frame (gld_AddPlane): gl_render owns it from then on.
// Without it the level stops with I_Error
//
//==============================================================================
procedure gld_ConfigureFlatCollector(const ACollector: TEngineGlSceneFlatCollector);

//==============================================================================
//
// gld_FlatCollector
//
// The collector given with gld_ConfigureFlatCollector: the walls give it the planes that fill
// the gaps of the missing textures
//
//==============================================================================
function gld_FlatCollector: TEngineGlSceneFlatCollector;

//==============================================================================
//
// gld_ConfigureWallCollector
//
// The class that collects the walls of a frame (gld_AddWall): gl_render owns it from then on.
// Without it the level stops with I_Error
//
//==============================================================================
procedure gld_ConfigureWallCollector(const ACollector: TEngineGlSceneWallCollector);

//==============================================================================
//
// gld_ConfigureWallPainter
//
//==============================================================================
procedure gld_ConfigureWallPainter(const APainter: TEngineGlSceneWallPainter);

//==============================================================================
//
// gld_ConfigureFlatPainter
//
//==============================================================================
procedure gld_ConfigureFlatPainter(const APainter: TEngineGlSceneFlatPainter);

//==============================================================================
//
// gld_ConfigureSpritePainter
//
//==============================================================================
procedure gld_ConfigureSpritePainter(const APainter: TEngineGlSceneSpritePainter);

//==============================================================================
//
// gld_ConfigureSceneDrawer
//
//==============================================================================
procedure gld_ConfigureSceneDrawer(const ADrawer: TEngineGlSceneDrawer);

//==============================================================================
//
// gld_ConfigureLightSorter
//
//==============================================================================
procedure gld_ConfigureLightSorter(const ASorter: TEngineGlSceneLightSorter);

//==============================================================================
//
// gld_ConfigureLightPainter
//
//==============================================================================
procedure gld_ConfigureLightPainter(const APainter: TEngineGlSceneLightPainter);

//==============================================================================
//
// gld_ConfigureInitializer
//
//==============================================================================
procedure gld_ConfigureInitializer(const AInitializer: TEngineGlInitializer);

//==============================================================================
//
// gld_ConfigureLevelPreprocessor
//
// The class that prepares the renderer for a loaded level (gld_PreprocessLevel): gl_render owns it from then on.
// Without it the level stops with I_Error
//
//==============================================================================
procedure gld_ConfigureLevelPreprocessor(const APreprocessor: TEngineGlLevelPreprocessor);

//==============================================================================
//
// gld_ConfigureSceneFrame
//
//==============================================================================
procedure gld_ConfigureSceneFrame(const AFrame: TEngineGlSceneFrame);

//==============================================================================
//
// gld_ConfigureSpriteCollector
//
// The class that collects the sprites of a frame (gld_AddSprite): gl_render owns it from then on.
// Without it the level stops with I_Error
//
//==============================================================================
procedure gld_ConfigureSpriteCollector(const ACollector: TEngineGlSceneSpriteCollector);

//==============================================================================
//
// gld_ConfigureFlatCarver
//
// The carver of the flats (IdTech1\GlLevel): gld_PreprocessSectors uses it; the composition
// root calls this, without it the level stops with I_Error
//
//==============================================================================
procedure gld_ConfigureFlatCarver(const ACarver: IGlFlatCarver);

//==============================================================================
//
// gld_ConfigureSectorPreprocessor
//
// The checks on the sectors (IdTech1\GlLevel): gld_PreprocessSectors uses them; the composition
// root calls this, without it the level stops with I_Error
//
//==============================================================================
procedure gld_ConfigureSectorPreprocessor(const APreprocessor: IGlSectorPreprocessor);

//==============================================================================
//
// gld_ConfigureDynamicLights
//
// The lights of the level (IdTech1\DynLights): gld_Init reads the lumps, R_ShutDownOpenGL
// forgets them, the sprites read their records. The composition root calls it; without it
// gld_Init stops with I_Error
//
//==============================================================================
procedure gld_ConfigureDynamicLights(const ACache: IDynLightRenderCache);

//==============================================================================
//
// gld_DrawLine
//
//==============================================================================

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface
  /// </summary>
  TGlRenderRoutines = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      extra_red: float = 0.0;
      extra_green: float = 0.0;
      extra_blue: float = 0.0;
      extra_alpha: float = 0.0;
    class var
      // the vertexes and texture coordinates of the flats, and the list of the loops of all the sectors:
      // filled when the level is loaded, read by the painters of the scene
      gld_vertexes: PGLVertexArray;
      gld_texcoords: PGLTexcoordArray;
      sectorloops: PGLSectorArray;
  public
    /// <summary>Light of the renderer for a light level of the map</summary>
    class function gld_CalcLightLevel(ALightlevel: integer): float; static;
    /// <summary>Sets the colour of a light with transparency</summary>
    class procedure gld_StaticLightAlpha(ALight: float; AAlpha: float); static;
    /// <summary>Adds a polygon of a subsector to the flat of its sector</summary>
    class procedure gld_AddFlatLoop(const ASectorid: integer; const APoints: PGlFixedPoint; const ACount: integer); static;
    /// <summary>Fills the screen with a flat</summary>
    class procedure gld_DrawBackground(const AName: string); static;
    /// <summary>Draws a part of the screen with a flat</summary>
    class procedure gld_DrawBackgroundFrame; static;
    /// <summary>Ends the drawing of the frame and shows it</summary>
    class procedure gld_Finish; static;
    /// <summary>Adds a sprite to the scene of the frame</summary>
    class procedure gld_AddSprite(AVspr: Pvissprite_t); static;
    /// <summary>Adds the walls of a seg to the scene of the frame</summary>
    class procedure gld_AddWall(ASeg: Pseg_t; const AIspolyobj: boolean = false; const ASsec: Psector_t = nil); static;
    /// <summary>Prepares OpenGL for the scene of the frame</summary>
    class procedure gld_StartDrawScene; static;
    /// <summary>Draws the walls, flats and sprites of the frame</summary>
    class procedure gld_DrawScene(APlayer: Pplayer_t); static;
    /// <summary>Ends the drawing of the scene</summary>
    class procedure gld_EndDrawScene; static;
    /// <summary>Adds the floor and the ceiling of a subsector to the scene of the frame</summary>
    class procedure gld_AddPlane(ASubsectornum: integer; AFloor, ACeiling: Pvisplane_t); static;
    /// <summary>Builds the geometry of the renderer for the loaded level</summary>
    class procedure gld_PreprocessLevel; static;
    /// <summary>Draws the weapon of the player</summary>
    class procedure gld_DrawWeapon(AWeaponlump: integer; AVis: Pvissprite_t; ALightlevel: integer); static;
    /// <summary>Initializes the OpenGL renderer</summary>
    class procedure gld_Init(AWidth, AHeight: integer); static;
    /// <summary>Applies a game palette as colour tint</summary>
    class procedure gld_SetPalette(APalette: integer); static;
    /// <summary>Draws a patch given by its lump number</summary>
    class procedure gld_DrawNumPatch(AX, AY: integer; ALump: integer; ACm: integer; AFlags: integer;
      const AZoomx: float = 1.0; const AZoomy: float = 1.0); static;
    /// <summary>Starts the drawing in screen coordinates</summary>
    class procedure gld_Enable2D; static;
    /// <summary>Ends the drawing in screen coordinates</summary>
    class procedure gld_Disable2D; static;
    /// <summary>Sets the colour of a light</summary>
    class procedure gld_StaticLight(ALight: float); static;
    /// <summary>Releases what belongs to the level</summary>
    class procedure gld_CleanMemory; static;
    /// <summary>Shuts the OpenGL renderer down</summary>
    class procedure R_ShutDownOpenGL; static;
  end;


implementation

uses
  doomstat,
  d_main,
  i_system,
  tables,
  doomtype,
  doomdef,
{$IFDEF DOOM}
  r_plane,
  st_stuff,
{$ENDIF}
{$IFDEF DOOM_OR_STRIFE}
  r_colormaps,
{$ENDIF}
  doomdata,
  info_h,
  g_game,
  v_video,
  v_data,
  info,
  sc_states,
  gl_ambient,
  gl_main,
  gl_misc,
  gl_tex,
  gl_sky,
  gl_lights,
  r_dynlights,
  gl_models,
  gl_voxels,
  vx_base,
  nd_main,
  gl_automap,
  gl_lightmaps,
  DelphiDoom.Engine.GlLightmap.Types,
  gl_clipper,
  gl_shadows,
  gl_slopes,
  p_3dfloors,
  p_maputl,
  p_mobj_h,
  p_local,
  p_setup,
  p_pspr,
  p_tick,
{$IFDEF DOOM_OR_STRIFE}
  r_bsp,
{$ENDIF}
  r_main,
  r_draw,
  r_data,
  r_sky,
  r_intrpl,
  r_things,
  r_lights,
  r_renderstyle,
  DelphiDoom.Scanner.Scanner,
  DelphiDoom.Engine.Scanner.Log,
  DelphiDoom.GlScene.Light,
  DelphiDoom.GlScene.PaletteTint,
  DelphiDoom.GlScene.SharedPalette,
  DelphiDoom.Engine.Gl2dMode,
  DelphiDoom.Engine.GlHudPainter,
  DelphiDoom.Engine.GlScene.Fog,
  DelphiDoom.Engine.GlShutdown,
  w_wad,
  z_zone;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TGlRenderData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      // given by the composition root (gld_ConfigureDynamicLights)
      gl_dynlights: IDynLightRenderCache = nil;
      // the carver of the flats (IdTech1\GlLevel), given by the composition root (gld_ConfigureFlatCarver)
      gld_flatcarver: IGlFlatCarver = nil;
      // the checks on the sectors (IdTech1\GlLevel), given by the composition root (gld_ConfigureSectorPreprocessor)
      gld_sectorpreprocessor: IGlSectorPreprocessor = nil;
    class var
      // given by the composition root (gld_ConfigureInitializer)
      gld_initializer: TEngineGlInitializer;
      last_palette: integer;
      // the walls, flats and sprites of the frame (IdTech1\GlScene), given by the composition root (gld_ConfigureDrawList)
      gld_drawlist: TGlSceneDrawList;
      // collects the flats of the frame, given by the composition root (gld_ConfigureFlatCollector)
      gld_flats: TEngineGlSceneFlatCollector;
      // collects the walls of the frame, given by the composition root (gld_ConfigureWallCollector)
      gld_walls: TEngineGlSceneWallCollector;
      // draws the walls of the frame, given by the composition root (gld_ConfigureWallPainter)
      gld_wallpainter: TEngineGlSceneWallPainter;
      // draws the flats of the frame, given by the composition root (gld_ConfigureFlatPainter)
      gld_flatpainter: TEngineGlSceneFlatPainter;
      // draws the sprites of the frame, given by the composition root (gld_ConfigureSpritePainter)
      gld_spritepainter: TEngineGlSceneSpritePainter;
      // draws the scene of the frame with the painters, given by the composition root (gld_ConfigureSceneDrawer)
      gld_scenedrawer: TEngineGlSceneDrawer;
      // sorts the dynamic lights of the frame, given by the composition root (gld_ConfigureLightSorter)
      gld_lightsorter: TEngineGlSceneLightSorter;
      // draws the dynamic lights of the frame, given by the composition root (gld_ConfigureLightPainter)
      gld_lightpainter: TEngineGlSceneLightPainter;
      // collects the sprites of the frame, given by the composition root (gld_ConfigureSpriteCollector)
      gld_sprites: TEngineGlSceneSpriteCollector;
      // the preparation of the level (IdTech1\OpenGl), given by the composition root (gld_ConfigureLevelPreprocessor)
      gld_levelpreprocessor: TEngineGlLevelPreprocessor;
      // given by the composition root (gld_ConfigureSceneFrame)
      gld_sceneframe: TEngineGlSceneFrame;
  end;

//==============================================================================
//
// gld_ConfigureDynamicLights
//
//==============================================================================
procedure gld_ConfigureDynamicLights(const ACache: IDynLightRenderCache);
begin
  TGlRenderData.gl_dynlights := ACache;
end;

{*
 * lookuptable for lightvalues
 * calculated as follow:
 * floatlight=(gammatable(usegamma, lighttable) + (1.0-exp((light^3)*gamma)) / (1.0-exp(1.0*gamma))) / 2;
 * gamma=-0,2;-2,0;-4,0;-6,0;-8,0
 * usegamme=0;1;2;3;4
 * light=0,0 .. 1,0
 *}

const
  gl_lighttable: array[0..GAMMASIZE - 1, 0..255] of float = (
  (
    0.0019607843, 0.0039215686, 0.0058823529, 0.0078431373, 0.0098039216, 0.0117697059, 0.0137304902, 0.0156962745,
    0.0176620588, 0.0196278431, 0.0215986275, 0.0235694118, 0.0255401961, 0.0275159804, 0.0294967647, 0.0314725490,
    0.0334583333, 0.0354441177, 0.0374299020, 0.0394206863, 0.0414164706, 0.0434172549, 0.0454180392, 0.0474238235,
    0.0494346078, 0.0514503922, 0.0534711765, 0.0554969608, 0.0575227451, 0.0595585294, 0.0615993137, 0.0636450980,
    0.0656958823, 0.0677516667, 0.0698124509, 0.0718832353, 0.0739540196, 0.0760348039, 0.0781255883, 0.0802213726,
    0.0823221569, 0.0844329412, 0.0865487255, 0.0886695099, 0.0908052941, 0.0929460784, 0.0950918627, 0.0972476471,
    0.0994134314, 0.1015892157, 0.1037700001, 0.1059607845, 0.1081615688, 0.1103723531, 0.1125931371, 0.1148189213,
    0.1170597059, 0.1193104901, 0.1215712744, 0.1238420587, 0.1261228432, 0.1284136277, 0.1307144118, 0.1330301962,
    0.1353559803, 0.1376917644, 0.1400425494, 0.1424033330, 0.1447741172, 0.1471599022, 0.1495606861, 0.1519714706,
    0.1543922547, 0.1568280396, 0.1592788234, 0.1617396078, 0.1642153921, 0.1667061763, 0.1692119612, 0.1717277449,
    0.1742635296, 0.1768093130, 0.1793700982, 0.1819458832, 0.1845416675, 0.1871474504, 0.1897682351, 0.1924040197,
    0.1950598035, 0.1977305890, 0.2004113732, 0.2031171560, 0.2058329412, 0.2085687255, 0.2113195098, 0.2140902933,
    0.2168760786, 0.2196768618, 0.2224976462, 0.2253384316, 0.2281942150, 0.2310699996, 0.2339607858, 0.2368715676,
    0.2398023542, 0.2427481388, 0.2457189201, 0.2487047068, 0.2517104910, 0.2547362762, 0.2577820587, 0.2608478424,
    0.2639336271, 0.2670394129, 0.2701651961, 0.2733109803, 0.2764817650, 0.2796675477, 0.2828783346, 0.2861091188,
    0.2893599003, 0.2926356861, 0.2959314691, 0.2992522563, 0.3025930409, 0.3059538229, 0.3093396089, 0.3127503917,
    0.3142203913, 0.3176711799, 0.3211519572, 0.3246527467, 0.3281785329, 0.3317243165, 0.3353000961, 0.3388958806,
    0.3425166691, 0.3461624544, 0.3498382357, 0.3535340218, 0.3572548046, 0.3610005916, 0.3647713753, 0.3685671556,
    0.3723929395, 0.3762437275, 0.3801195122, 0.3840202935, 0.3879510784, 0.3919068600, 0.3958876457, 0.3998984349,
    0.4039342134, 0.4080000028, 0.4120907814, 0.4162115710, 0.4203623567, 0.4245381390, 0.4287439248, 0.4329747073,
    0.4372354933, 0.4415262679, 0.4458470534, 0.4501978498, 0.4545786274, 0.4589844092, 0.4634251938, 0.4678959744,
    0.4723917591, 0.4769225467, 0.4814833303, 0.4860741249, 0.4906949006, 0.4953456872, 0.5000314767, 0.5047472622,
    0.5094930437, 0.5142738281, 0.5190846085, 0.5239253849, 0.5288011791, 0.5337069544, 0.5386477474, 0.5436235284,
    0.5486293203, 0.5536701001, 0.5587458828, 0.5638516615, 0.5689924579, 0.5741682423, 0.5793790145, 0.5846197977,
    0.5899005906, 0.5952113794, 0.6005621630, 0.6059429426, 0.6113637319, 0.6168145172, 0.6223052972, 0.6278310800,
    0.6333918656, 0.6389876541, 0.6446234373, 0.6502942084, 0.6560000122, 0.6617457808, 0.6675265672, 0.6733423415,
    0.6791981404, 0.6850939339, 0.6910247154, 0.6969954916, 0.7030012855, 0.7090470444, 0.7151328575, 0.7212536288,
    0.7274144246, 0.7336151853, 0.7398559706, 0.7461367505, 0.7524575550, 0.7588133474, 0.7652141115, 0.7716549001,
    0.7781306767, 0.7846514846, 0.7912122573, 0.7978180316, 0.8044588236, 0.8111446171, 0.8178704054, 0.8246361883,
    0.8314419660, 0.8382927452, 0.8451885258, 0.8521243012, 0.8591001012, 0.8661208728, 0.8731866757, 0.8802924436,
    0.8874432427, 0.8946340068, 0.9018698021, 0.9091505990, 0.9164763676, 0.9238471675, 0.9312579323, 0.9387137284,
    0.9462195031, 0.9537653022, 0.9613560730, 0.9689968522, 0.9766776558, 0.9844034312, 0.9921792148, 1.0000000000
  ),
  (
    0.0039215686, 0.0078431373, 0.0098039216, 0.0137254902, 0.0156912745, 0.0196178431, 0.0215836275, 0.0235544118,
    0.0274859804, 0.0294617647, 0.0314425490, 0.0353891177, 0.0373749020, 0.0393706863, 0.0413664706, 0.0453330392,
    0.0473438235, 0.0493646079, 0.0513853922, 0.0534211765, 0.0574227451, 0.0594685294, 0.0615243137, 0.0635950981,
    0.0656708824, 0.0677566667, 0.0718132353, 0.0739190196, 0.0760398039, 0.0781705883, 0.0803113725, 0.0824671568,
    0.0846329411, 0.0887745097, 0.0909702942, 0.0931810783, 0.0954018628, 0.0976376471, 0.0998934313, 0.1021642157,
    0.1044450001, 0.1067457842, 0.1110273528, 0.1133631374, 0.1157139214, 0.1180847060, 0.1204754904, 0.1228812746,
    0.1253070589, 0.1277578433, 0.1302236270, 0.1327094118, 0.1352151959, 0.1377409800, 0.1402917647, 0.1428625494,
    0.1474141177, 0.1500299021, 0.1526656867, 0.1553264708, 0.1580072550, 0.1607130396, 0.1634438237, 0.1661996073,
    0.1689803914, 0.1717811765, 0.1746119614, 0.1774627455, 0.1803435294, 0.1832493137, 0.1861800984, 0.1891358816,
    0.1921216665, 0.1951324519, 0.1981732351, 0.2012390187, 0.2043298047, 0.2074505885, 0.2106013740, 0.2137771580,
    0.2169829418, 0.2202187253, 0.2234795093, 0.2267702930, 0.2300910802, 0.2334418635, 0.2368226465, 0.2402334330,
    0.2436692162, 0.2471399985, 0.2506357850, 0.2541615675, 0.2577223528, 0.2613081385, 0.2649289234, 0.2685747049,
    0.2722554893, 0.2759662734, 0.2797020580, 0.2834728417, 0.2872736288, 0.2911044120, 0.2949651987, 0.2988559814,
    0.3027767676, 0.3067325492, 0.3107133349, 0.3147241166, 0.3187699012, 0.3228406900, 0.3269414673, 0.3310722556,
    0.3352380392, 0.3394288270, 0.3436496108, 0.3478953913, 0.3521761747, 0.3545211779, 0.3588569614, 0.3632227485,
    0.3676185315, 0.3720393113, 0.3764850952, 0.3809608826, 0.3854666660, 0.3899974536, 0.3945532379, 0.3991390182,
    0.4037498101, 0.4083855913, 0.4130463766, 0.4177321512, 0.4224429448, 0.4271787276, 0.4319395147, 0.4367202990,
    0.4415260726, 0.4443960810, 0.4492468561, 0.4541226503, 0.4590184269, 0.4639342158, 0.4688700020, 0.4738307775,
    0.4788065734, 0.4838073585, 0.4888231342, 0.4938539153, 0.4989047087, 0.5039754846, 0.5090612808, 0.5141670595,
    0.5192828369, 0.5224578422, 0.5276036305, 0.5327644094, 0.5379401937, 0.5431309836, 0.5483317721, 0.5535425443,
    0.5587683370, 0.5639991215, 0.5692448966, 0.5745006853, 0.5797614659, 0.5850322600, 0.5883472617, 0.5936330465,
    0.5989238231, 0.6042246133, 0.6095254034, 0.6148311706, 0.6201419744, 0.6254527484, 0.6307685291, 0.6360893167,
    0.6414050974, 0.6467258850, 0.6500808814, 0.6554016689, 0.6607174497, 0.6660332305, 0.6713440342, 0.6766548082,
    0.6819555984, 0.6872563588, 0.6925521422, 0.6978429486, 0.7031237116, 0.7064387133, 0.7117045156, 0.7169652813,
    0.7222160930, 0.7274568613, 0.7326876458, 0.7379034398, 0.7431142269, 0.7483099937, 0.7534957768, 0.7567007781,
    0.7618615570, 0.7670023385, 0.7721281295, 0.7772439068, 0.7823397167, 0.7874204763, 0.7924812684, 0.7975270699,
    0.8025528443, 0.8056028437, 0.8105936302, 0.8155644192, 0.8205152110, 0.8254459755, 0.8303567725, 0.8352425356,
    0.8401083310, 0.8449541292, 0.8478141090, 0.8526149057, 0.8573906981, 0.8621464635, 0.8668722476, 0.8715780345,
    0.8762588171, 0.8809096187, 0.8855403931, 0.8881853790, 0.8927611681, 0.8973119530, 0.9018377338, 0.9063385402,
    0.9108093060, 0.9152550973, 0.9196708777, 0.9221008697, 0.9264616648, 0.9307974558, 0.9351032359, 0.9393790050,
    0.9436297998, 0.9478505836, 0.9520463633, 0.9562071550, 0.9583821583, 0.9624879350, 0.9665687373, 0.9706145219,
    0.9746353023, 0.9786260718, 0.9825868602, 0.9865226444, 0.9884626564, 0.9923384187, 0.9961842297, 1.0000000000
  ),
  (
    0.0078431373, 0.0137254902, 0.0176470588, 0.0215736275, 0.0255001961, 0.0294267647, 0.0333583333, 0.0372949020,
    0.0412414706, 0.0432272549, 0.0471838235, 0.0511453922, 0.0531511765, 0.0571327451, 0.0591585294, 0.0631600980,
    0.0652108824, 0.0692324510, 0.0713032353, 0.0753498039, 0.0774505882, 0.0795663726, 0.0836579412, 0.0858087255,
    0.0899302941, 0.0921110785, 0.0943118629, 0.0965326471, 0.1007292157, 0.1029899999, 0.1052657843, 0.1095273530,
    0.1118531371, 0.1141989217, 0.1165697059, 0.1209262744, 0.1233470589, 0.1257928430, 0.1282686272, 0.1307644117,
    0.1352559805, 0.1378117644, 0.1403925488, 0.1430083332, 0.1456541174, 0.1483299022, 0.1529964703, 0.1557372549,
    0.1585080393, 0.1613088235, 0.1641496080, 0.1670203914, 0.1699261757, 0.1728719602, 0.1758477446, 0.1808193142,
    0.1838700980, 0.1869608821, 0.1900866671, 0.1932474513, 0.1964482357, 0.1996890204, 0.2029648043, 0.2062855878,
    0.2096413722, 0.2130421582, 0.2164779414, 0.2199587261, 0.2234795093, 0.2270402946, 0.2306410784, 0.2342868636,
    0.2399334317, 0.2436642169, 0.2474350005, 0.2512457826, 0.2551015700, 0.2589973520, 0.2629381356, 0.2669189213,
    0.2709447048, 0.2750104905, 0.2791212777, 0.2832720558, 0.2874628436, 0.2917036248, 0.2959794088, 0.2983394100,
    0.3027001977, 0.3071059795, 0.3115467640, 0.3160325501, 0.3205583309, 0.3251241213, 0.3297348983, 0.3343806856,
    0.3390664677, 0.3437872525, 0.3485530388, 0.3533538206, 0.3581896051, 0.3630653918, 0.3679761739, 0.3729269582,
    0.3779077459, 0.3829235291, 0.3879743076, 0.3910993195, 0.3962150969, 0.4013658771, 0.4065466682, 0.4117574554,
    0.4169982386, 0.4222690178, 0.4275648012, 0.4328905956, 0.4382413792, 0.4436221588, 0.4490229358, 0.4524879475,
    0.4579337260, 0.4634045086, 0.4688952886, 0.4744060809, 0.4799368556, 0.4854826506, 0.4910484282, 0.4966292112,
    0.5022249997, 0.5058700025, 0.5114957870, 0.5171265634, 0.5227723602, 0.5284231340, 0.5340839213, 0.5397547073,
    0.5454254933, 0.5491454937, 0.5548262784, 0.5605120550, 0.5662028384, 0.5718886150, 0.5775744214, 0.5832601980,
    0.5869801835, 0.5926609831, 0.5983317691, 0.6039975483, 0.6096583207, 0.6153041324, 0.6209449075, 0.6246149145,
    0.6302306854, 0.6358364726, 0.6414272692, 0.6470030454, 0.6525638310, 0.6581046193, 0.6616645961, 0.6671703965,
    0.6726561697, 0.6781169686, 0.6835577403, 0.6889785146, 0.6924085235, 0.6977793193, 0.7031201042, 0.7084358850,
    0.7137266616, 0.7189874571, 0.7222574573, 0.7274632377, 0.7326340301, 0.7377748117, 0.7428805754, 0.7479563581,
    0.7510413753, 0.7560471523, 0.7610229482, 0.7659637263, 0.7708645097, 0.7737744979, 0.7786053054, 0.7833960885,
    0.7881518538, 0.7928726610, 0.7955926594, 0.8002334175, 0.8048342108, 0.8093999863, 0.8139257969, 0.8184115829,
    0.8208915832, 0.8252973500, 0.8296631520, 0.8339839226, 0.8382697053, 0.8405547089, 0.8447554954, 0.8489162872,
    0.8530370544, 0.8551570724, 0.8591978502, 0.8631986333, 0.8671594217, 0.8710801855, 0.8729951933, 0.8768359677,
    0.8806367772, 0.8843975622, 0.8881183227, 0.8898383339, 0.8934841117, 0.8970848881, 0.9006556832, 0.9022206926,
    0.9057164753, 0.9091672565, 0.9125880268, 0.9159688322, 0.9173538355, 0.9206646054, 0.9239403874, 0.9271811815,
    0.9284261735, 0.9315969619, 0.9347377394, 0.9378435289, 0.9409193075, 0.9420043207, 0.9450151004, 0.9479958692,
    0.9509466569, 0.9519116561, 0.9548024516, 0.9576682431, 0.9605040236, 0.9613490088, 0.9641298040, 0.9668855951,
    0.9696163820, 0.9703613805, 0.9730421591, 0.9756979336, 0.9783287337, 0.9789787224, 0.9815645210, 0.9841302924,
    0.9866710895, 0.9891968663, 0.9897368546, 0.9922176596, 0.9946834443, 0.9971242248, 0.9975892304, 1.0000000000
  ),
  (
    0.0156862745, 0.0235294118, 0.0313725490, 0.0372599020, 0.0431472549, 0.0470838235, 0.0529811765, 0.0569227451,
    0.0608793137, 0.0667966667, 0.0707682353, 0.0747498039, 0.0787463726, 0.0807921569, 0.0848087255, 0.0888452941,
    0.0928968627, 0.0969684314, 0.0990942157, 0.1032057844, 0.1053715686, 0.1095181372, 0.1136947059, 0.1159254902,
    0.1201470588, 0.1224328432, 0.1267094118, 0.1290451961, 0.1314159805, 0.1357775488, 0.1382083334, 0.1426299021,
    0.1451256861, 0.1476514708, 0.1521780391, 0.1547738234, 0.1574096079, 0.1600853919, 0.1647569611, 0.1675077454,
    0.1702985290, 0.1731293139, 0.1779658827, 0.1808816666, 0.1838424511, 0.1868482352, 0.1898940197, 0.1949505874,
    0.1980963716, 0.2012821562, 0.2045179416, 0.2078037260, 0.2111395094, 0.2145252936, 0.2199168636, 0.2234026477,
    0.2269384307, 0.2305292158, 0.2341700017, 0.2378607848, 0.2416065680, 0.2454073515, 0.2492581357, 0.2531639202,
    0.2571247048, 0.2611404897, 0.2652112747, 0.2693320605, 0.2735128422, 0.2777486278, 0.2820344104, 0.2863801964,
    0.2907759832, 0.2952267664, 0.2997375492, 0.3042983328, 0.3089141166, 0.3135799013, 0.3183006861, 0.3230764712,
    0.3279072564, 0.3327880424, 0.3377188219, 0.3427046090, 0.3477353901, 0.3528211789, 0.3579519617, 0.3631377448,
    0.3683635300, 0.3736443153, 0.3789650954, 0.3843358838, 0.3877858826, 0.3932466666, 0.3987424534, 0.4042832417,
    0.4098690166, 0.4154898092, 0.4211455897, 0.4268463718, 0.4325771499, 0.4363821614, 0.4421829452, 0.4480137249,
    0.4538795076, 0.4597702943, 0.4656910771, 0.4716368641, 0.4776126471, 0.4816476431, 0.4876634357, 0.4937042176,
    0.4997600049, 0.5058357896, 0.5119265648, 0.5160665693, 0.5221873555, 0.5283131336, 0.5344489252, 0.5405947007,
    0.5467454829, 0.5509404876, 0.5571012685, 0.5632570575, 0.5694178384, 0.5755736423, 0.5817244246, 0.5859094157,
    0.5920501843, 0.5981809692, 0.6043017703, 0.6104075510, 0.6145375568, 0.6206183334, 0.6266791126, 0.6327198945,
    0.6387406790, 0.6427806818, 0.6487564648, 0.6547072436, 0.6606330481, 0.6645730344, 0.6704388170, 0.6762795954,
    0.6820853860, 0.6878611656, 0.6916361662, 0.6973419699, 0.7030077491, 0.7086385404, 0.7122685229, 0.7178193248,
    0.7233301021, 0.7287958780, 0.7322608748, 0.7376416544, 0.7429774623, 0.7482682389, 0.7515482229, 0.7567440195,
    0.7618948146, 0.7669956014, 0.7700855956, 0.7750863658, 0.7800421643, 0.7849429478, 0.7878329386, 0.7926337352,
    0.7973795167, 0.8001145057, 0.8047603004, 0.8093560869, 0.8138918514, 0.8164218600, 0.8208576378, 0.8252384303,
    0.8276084302, 0.8318892061, 0.8361149967, 0.8402907790, 0.8424507917, 0.8465265574, 0.8505473677, 0.8525523487,
    0.8564731424, 0.8603439277, 0.8641647048, 0.8659747190, 0.8696954795, 0.8733712683, 0.8750362644, 0.8786120664,
    0.8821478438, 0.8836728287, 0.8871136261, 0.8905094220, 0.8919044091, 0.8952152089, 0.8984809773, 0.9017067510,
    0.9029317754, 0.9060775597, 0.9091783424, 0.9102883299, 0.9133141300, 0.9163049124, 0.9172998927, 0.9202206993,
    0.9231064583, 0.9239964748, 0.9268122580, 0.9295980302, 0.9303930369, 0.9331188170, 0.9358096092, 0.9365146130,
    0.9391503901, 0.9417611631, 0.9423811706, 0.9449369582, 0.9474727486, 0.9480177436, 0.9505035257, 0.9529643035,
    0.9534393228, 0.9558601059, 0.9582558849, 0.9586708823, 0.9610316734, 0.9614116530, 0.9637324493, 0.9660382253,
    0.9663632495, 0.9686390145, 0.9708948120, 0.9711748048, 0.9734055982, 0.9756163644, 0.9758613693, 0.9780471611,
    0.9802279462, 0.9804329266, 0.9825837305, 0.9827687135, 0.9849044970, 0.9870302968, 0.9871852987, 0.9892910713,
    0.9913918669, 0.9915218647, 0.9936026331, 0.9956784246, 0.9957884250, 0.9978542029, 0.9979492127, 1.0000000000
  ),
  (
    0.0313725490, 0.0450980392, 0.0549019608, 0.0627500980, 0.0706032353, 0.0765005882, 0.0824029412, 0.0883202941,
    0.0942426471, 0.0982142157, 0.1041615686, 0.1081631372, 0.1121797059, 0.1181770588, 0.1222286275, 0.1263051961,
    0.1303967648, 0.1345183333, 0.1366991176, 0.1408656863, 0.1450622549, 0.1492888235, 0.1515846078, 0.1558661764,
    0.1601877450, 0.1625785294, 0.1669700978, 0.1694308822, 0.1738974511, 0.1764382351, 0.1809848041, 0.1836105881,
    0.1882371572, 0.1909479412, 0.1937087251, 0.1984752939, 0.2013310782, 0.2042318632, 0.2091484317, 0.2121492156,
    0.2152099999, 0.2183207841, 0.2234473537, 0.2266681374, 0.2299439213, 0.2332797065, 0.2366704901, 0.2401212750,
    0.2455978431, 0.2491686271, 0.2528044119, 0.2565001961, 0.2602559799, 0.2640767644, 0.2679625478, 0.2719133337,
    0.2759291186, 0.2800049029, 0.2841506855, 0.2883614706, 0.2926372546, 0.2969780375, 0.3013888223, 0.3078253903,
    0.3104003929, 0.3150111774, 0.3196819577, 0.3244227473, 0.3292235290, 0.3340943164, 0.3390300952, 0.3440308803,
    0.3490916650, 0.3542174485, 0.3594082383, 0.3646640195, 0.3699748009, 0.3753505886, 0.3807863759, 0.3862771559,
    0.3898671586, 0.3954779376, 0.4011387249, 0.4068595118, 0.4126302921, 0.4184560800, 0.4243318613, 0.4302576509,
    0.4342676427, 0.4402884272, 0.4463492214, 0.4524599940, 0.4586057843, 0.4647965612, 0.4690615716, 0.4753273461,
    0.4816231315, 0.4879539198, 0.4943147040, 0.4987447001, 0.5051604845, 0.5116012732, 0.5180670659, 0.5245528412,
    0.5290928375, 0.5356136305, 0.5421444072, 0.5486901895, 0.5532852009, 0.5598459737, 0.5664167601, 0.5729875464,
    0.5775975484, 0.5841683348, 0.5907341144, 0.5972948871, 0.6018898986, 0.6084306740, 0.6149614657, 0.6214772667,
    0.6260122563, 0.6324930397, 0.6389538257, 0.6434288232, 0.6498396009, 0.6562203974, 0.6625761898, 0.6669361802,
    0.6732269737, 0.6794827495, 0.6837427531, 0.6899235164, 0.6960643149, 0.7001993275, 0.7062550999, 0.7122608939,
    0.7182266633, 0.7221816699, 0.7280474525, 0.7338632268, 0.7376632315, 0.7433740123, 0.7490298077, 0.7526698038,
    0.7582105921, 0.7636963653, 0.7671663689, 0.7725321579, 0.7778429319, 0.7811329295, 0.7863187125, 0.7894887259,
    0.7945495180, 0.7995552950, 0.8025302820, 0.8074110681, 0.8122218485, 0.8150118525, 0.8197026488, 0.8243234394,
    0.8269234238, 0.8314242302, 0.8338992237, 0.8382700026, 0.8425807894, 0.8448657931, 0.8490515592, 0.8531773630,
    0.8552823607, 0.8592881505, 0.8612731342, 0.8651589101, 0.8689897008, 0.8707997150, 0.8745104917, 0.8762104758,
    0.8798162887, 0.8833620499, 0.8848970483, 0.8883428526, 0.8897778344, 0.8931186152, 0.8964144244, 0.8976944043,
    0.9008952037, 0.9020852104, 0.9051909701, 0.9082517582, 0.9093117672, 0.9122875590, 0.9132625420, 0.9161583443,
    0.9170533379, 0.9198741278, 0.9226599000, 0.9234448932, 0.9261556828, 0.9268756771, 0.9295214678, 0.9301814700,
    0.9327672686, 0.9353230265, 0.9358880487, 0.9383888213, 0.9389038352, 0.9413545995, 0.9418196052, 0.9442203910,
    0.9446403951, 0.9469961794, 0.9493319663, 0.9496919486, 0.9519877408, 0.9523077581, 0.9545685326, 0.9548535322,
    0.9570843256, 0.9573393143, 0.9595400967, 0.9597651042, 0.9619358757, 0.9621358791, 0.9642816762, 0.9664224368,
    0.9665874522, 0.9687032384, 0.9688482267, 0.9709440155, 0.9710740133, 0.9731548115, 0.9732648119, 0.9753305898,
    0.9754305766, 0.9774813639, 0.9775663601, 0.9796071637, 0.9796771693, 0.9817079295, 0.9817729284, 0.9837937346,
    0.9838487199, 0.9858595125, 0.9859045140, 0.9879102998, 0.9879502945, 0.9899510735, 0.9899860913, 0.9919768567,
    0.9920068677, 0.9939926561, 0.9940176603, 0.9960034189, 0.9979842304, 0.9980042278, 0.9999850094, 1.0000000000
  ));

//==============================================================================
//
// gld_CalcLightLevel
//
//==============================================================================
class function TGlRenderRoutines.gld_CalcLightLevel(ALightlevel: integer): float;
begin
  result := TGlSceneLight.Level(@gl_lighttable, TVideoRoutines.usegamma, ALightlevel);
end;

//==============================================================================
//
// gld_StaticLightAlpha
//
//==============================================================================
class procedure TGlRenderRoutines.gld_StaticLightAlpha(ALight: float; AAlpha: float);
begin
  if TGameSession.Players[TGameSession.displayplayer].fixedcolormap <> 0 then
    glColor4f(1.0, 1.0, 1.0, AAlpha)
  else
    glColor4f(ALight, ALight, ALight, AAlpha);
end;

//==============================================================================
//
// gld_StaticLight
//
//==============================================================================
class procedure TGlRenderRoutines.gld_StaticLight(ALight: float);
begin
  if TGameSession.Players[TGameSession.displayplayer].fixedcolormap <> 0 then
    glColor4f(1.0, 1.0, 1.0, 1.0)
  else
    glColor4f(ALight, ALight, ALight, 1.0);
end;

//==============================================================================
//
// gld_Init
//
//==============================================================================
class procedure TGlRenderRoutines.gld_Init(AWidth, AHeight: integer);
begin
  if not Assigned(TGlRenderData.gld_initializer) then
    I_Error('gld_Init(): the initializer is not configured (ComposeEngine was not called)');
  TGlRenderData.gld_initializer.Initialize(AWidth, AHeight, TGlRenderData.gl_dynlights);
end;

//==============================================================================
//
// gld_DrawNumPatch
//
//==============================================================================
class procedure TGlRenderRoutines.gld_DrawNumPatch(AX, AY: integer; ALump: integer; ACm: integer; AFlags: integer;
  const AZoomx: float = 1.0; const AZoomy: float = 1.0);
begin
  TEngineGlHudPainter.DrawNumPatch(AX, AY, ALump, ACm, AFlags, AZoomx, AZoomy);
end;

//==============================================================================
//
// gld_DrawBackground
//
//==============================================================================
class procedure TGlRenderRoutines.gld_DrawBackground(const AName: string);
begin
  TEngineGlHudPainter.DrawBackground(AName);
end;

//==============================================================================
//
// gld_DrawBackgroundFrame
//
//==============================================================================
class procedure TGlRenderRoutines.gld_DrawBackgroundFrame;
begin
  TEngineGlHudPainter.DrawBackgroundFrame;
end;

//==============================================================================
//
// gld_DrawWeapon
//
//==============================================================================
class procedure TGlRenderRoutines.gld_DrawWeapon(AWeaponlump: integer; AVis: Pvissprite_t; ALightlevel: integer);
begin
  TEngineGlHudPainter.DrawWeapon(AWeaponlump, AVis, ALightlevel);
end;

//==============================================================================
//
// gld_SetPalette
//
//==============================================================================
class procedure TGlRenderRoutines.gld_SetPalette(APalette: integer);
var
  LPlaypal: PByteArray;
  LPlpal: PByteArray;
  LPal: array[0..GL_SHARED_PALETTE_BYTES - 1] of byte;
  LTint: TGlScenePaletteTint;
begin
  extra_red := 0.0;
  extra_green := 0.0;
  extra_blue := 0.0;
  extra_alpha := 0.0;
  if APalette < 0 then
    APalette := TGlRenderData.last_palette;
  TGlRenderData.last_palette := APalette;
  if TGlDefsState.gl_shared_texture_palette then
  begin

    LPlaypal := TVideoDataRoutines.V_ReadPalette(PU_STATIC);
    LPlpal := @LPlaypal[768];
    TGlSceneSharedPalette.Build(System.PByte(LPlpal), System.PByte(TRendererMain.fixedcolormap), TGlTextureRoutines.transparent_pal_index,
      System.PByte(@LPal));

    TZoneRoutines.Z_ChangeTag(LPlaypal, PU_CACHE);
    TGlDefsState.gld_ColorTableEXT(GL_SHARED_TEXTURE_PALETTE_EXT, GL_RGBA, 256, GL_RGBA, GL_UNSIGNED_BYTE, @LPal);
  end
  else
  begin
    LTint := TGlScenePaletteTints.Compute(APalette,
{$IFDEF HEXEN}True
{$ELSE}False
{$ENDIF});
    extra_red := LTint.Red;
    extra_green := LTint.Green;
    extra_blue := LTint.Blue;
    extra_alpha := LTint.Alpha;
  end;
end;

//==============================================================================
//
// gld_Enable2D
//
//==============================================================================
class procedure TGlRenderRoutines.gld_Enable2D;
begin
  TEngineGl2dMode.Enable;
end;

//==============================================================================
//
// gld_Disable2D
//
//==============================================================================
class procedure TGlRenderRoutines.gld_Disable2D;
begin
  TEngineGl2dMode.Disable;
end;

//==============================================================================
//
// gld_Finish
//
//==============================================================================
class procedure TGlRenderRoutines.gld_Finish;
begin
  TEngineGl2dMode.Finish;
end;

{*****************************
 *
 * FLATS
 *
 *****************************}

{* proff - 05/15/2000
 * The idea and algorithm to compute the flats with nodes and subsectors is
 * originaly from JHexen. I have redone it.
 *}

//==============================================================================
//
// gld_ConfigureFlatCarver
//
//==============================================================================
procedure gld_ConfigureFlatCarver(const ACarver: IGlFlatCarver);
begin
  TGlRenderData.gld_flatcarver := ACarver;
end;

//==============================================================================
//
// gld_ConfigureSectorPreprocessor
//
//==============================================================================
procedure gld_ConfigureSectorPreprocessor(const APreprocessor: IGlSectorPreprocessor);
begin
  TGlRenderData.gld_sectorpreprocessor := APreprocessor;
end;

//==============================================================================
//
// gld_SceneItemSizes
//
//==============================================================================
function gld_SceneItemSizes: TGlSceneItemSizes;
begin
  result.Wall := SizeOf(GLWall);
  result.Flat := SizeOf(GLFlat);
  result.Sprite := SizeOf(GLSprite);
end;

//==============================================================================
//
// gld_ConfigureDrawList
//
//==============================================================================
procedure gld_ConfigureDrawList(const ADrawList: TGlSceneDrawList);
begin
  if TGlRenderData.gld_drawlist <> ADrawList then
    TGlRenderData.gld_drawlist.Free;
  TGlRenderData.gld_drawlist := ADrawList;
end;

//==============================================================================
//
// gld_SceneDrawList
//
//==============================================================================
function gld_SceneDrawList: TGlSceneDrawList;
begin
  result := TGlRenderData.gld_drawlist;
end;

//==============================================================================
//
// gld_LightTable
//
//==============================================================================
function gld_LightTable: PGlSceneLightTable;
begin
  result := @gl_lighttable;
end;

//==============================================================================
//
// gld_ConfigureFlatCollector
//
//==============================================================================
procedure gld_ConfigureFlatCollector(const ACollector: TEngineGlSceneFlatCollector);
begin
  if TGlRenderData.gld_flats <> ACollector then
    TGlRenderData.gld_flats.Free;
  TGlRenderData.gld_flats := ACollector;
end;

//==============================================================================
//
// gld_FlatCollector
//
//==============================================================================
function gld_FlatCollector: TEngineGlSceneFlatCollector;
begin
  result := TGlRenderData.gld_flats;
end;

//==============================================================================
//
// gld_ConfigureWallCollector
//
//==============================================================================
procedure gld_ConfigureWallCollector(const ACollector: TEngineGlSceneWallCollector);
begin
  if TGlRenderData.gld_walls <> ACollector then
    TGlRenderData.gld_walls.Free;
  TGlRenderData.gld_walls := ACollector;
end;

//==============================================================================
//
// gld_ConfigureWallPainter
//
//==============================================================================
procedure gld_ConfigureWallPainter(const APainter: TEngineGlSceneWallPainter);
begin
  if TGlRenderData.gld_wallpainter <> APainter then
    TGlRenderData.gld_wallpainter.Free;
  TGlRenderData.gld_wallpainter := APainter;
end;

//==============================================================================
//
// gld_ConfigureFlatPainter
//
//==============================================================================
procedure gld_ConfigureFlatPainter(const APainter: TEngineGlSceneFlatPainter);
begin
  if TGlRenderData.gld_flatpainter <> APainter then
    TGlRenderData.gld_flatpainter.Free;
  TGlRenderData.gld_flatpainter := APainter;
end;

//==============================================================================
//
// gld_ConfigureSpritePainter
//
//==============================================================================
procedure gld_ConfigureSpritePainter(const APainter: TEngineGlSceneSpritePainter);
begin
  if TGlRenderData.gld_spritepainter <> APainter then
    TGlRenderData.gld_spritepainter.Free;
  TGlRenderData.gld_spritepainter := APainter;
end;

//==============================================================================
//
// gld_ConfigureSceneDrawer
//
//==============================================================================
procedure gld_ConfigureSceneDrawer(const ADrawer: TEngineGlSceneDrawer);
begin
  if TGlRenderData.gld_scenedrawer <> ADrawer then
    TGlRenderData.gld_scenedrawer.Free;
  TGlRenderData.gld_scenedrawer := ADrawer;
end;

//==============================================================================
//
// gld_ConfigureLightSorter
//
//==============================================================================
procedure gld_ConfigureLightSorter(const ASorter: TEngineGlSceneLightSorter);
begin
  if TGlRenderData.gld_lightsorter <> ASorter then
    TGlRenderData.gld_lightsorter.Free;
  TGlRenderData.gld_lightsorter := ASorter;
end;

//==============================================================================
//
// gld_ConfigureLightPainter
//
//==============================================================================
procedure gld_ConfigureLightPainter(const APainter: TEngineGlSceneLightPainter);
begin
  if TGlRenderData.gld_lightpainter <> APainter then
    TGlRenderData.gld_lightpainter.Free;
  TGlRenderData.gld_lightpainter := APainter;
end;

//==============================================================================
//
// gld_ConfigureInitializer
//
//==============================================================================
procedure gld_ConfigureInitializer(const AInitializer: TEngineGlInitializer);
begin
  if TGlRenderData.gld_initializer <> AInitializer then
    TGlRenderData.gld_initializer.Free;
  TGlRenderData.gld_initializer := AInitializer;
end;

//==============================================================================
//
// gld_ConfigureSpriteCollector
//
//==============================================================================
procedure gld_ConfigureSpriteCollector(const ACollector: TEngineGlSceneSpriteCollector);
begin
  if TGlRenderData.gld_sprites <> ACollector then
    TGlRenderData.gld_sprites.Free;
  TGlRenderData.gld_sprites := ACollector;
end;

//==============================================================================
//
// gld_AddFlatLoop
//
// A convex polygon of a flat (a fan of the points) is added to the vertex arrays and to the
// loops of its sector. The points of the carver are in fixed point.
//
//==============================================================================
class procedure TGlRenderRoutines.gld_AddFlatLoop(const ASectorid: integer; const APoints: PGlFixedPoint; const ACount: integer);
begin
  TGlRenderData.gld_levelpreprocessor.AddFlatLoop(ASectorid, APoints, ACount);
end;

//==============================================================================
//
// gld_ConfigureLevelPreprocessor
//
//==============================================================================
procedure gld_ConfigureLevelPreprocessor(const APreprocessor: TEngineGlLevelPreprocessor);
begin
  if TGlRenderData.gld_levelpreprocessor <> APreprocessor then
    TGlRenderData.gld_levelpreprocessor.Free;
  TGlRenderData.gld_levelpreprocessor := APreprocessor;
end;

//==============================================================================
//
// gld_ConfigureSceneFrame
//
//==============================================================================
procedure gld_ConfigureSceneFrame(const AFrame: TEngineGlSceneFrame);
begin
  if TGlRenderData.gld_sceneframe <> AFrame then
    TGlRenderData.gld_sceneframe.Free;
  TGlRenderData.gld_sceneframe := AFrame;
end;

//==============================================================================
//
// gld_StartDrawScene
//
//==============================================================================
class procedure TGlRenderRoutines.gld_StartDrawScene;
begin
  TGlRenderData.gld_sceneframe.Start;
end;

//==============================================================================
//
// gld_EndDrawScene
//
//==============================================================================
class procedure TGlRenderRoutines.gld_EndDrawScene;
begin
  TGlRenderData.gld_sceneframe.Finish;
end;

//==============================================================================
//
// gld_AddWall
//
//==============================================================================
class procedure TGlRenderRoutines.gld_AddWall(ASeg: Pseg_t; const AIspolyobj: boolean = false; const ASsec: Psector_t = nil);
begin
  TGlRenderData.gld_walls.Add(ASeg, AIspolyobj, ASsec);
end;

//==============================================================================
//
// gld_AddPlane
//
//==============================================================================
class procedure TGlRenderRoutines.gld_AddPlane(ASubsectornum: integer; AFloor, ACeiling: Pvisplane_t);
begin
  TGlRenderData.gld_flats.AddPlane(ASubsectornum, AFloor, ACeiling);
end;

(*****************
 *               *
 * Sprites       *
 *               *
 *****************)

//==============================================================================
//
// gld_AddSprite
//
//==============================================================================
class procedure TGlRenderRoutines.gld_AddSprite(AVspr: Pvissprite_t);
begin
  TGlRenderData.gld_sprites.Add(AVspr);
end;

(*****************
 *               *
 * Draw          *
 *               *
 *****************)

//==============================================================================
//
// gld_DrawScene
//
//==============================================================================
class procedure TGlRenderRoutines.gld_DrawScene(APlayer: Pplayer_t);
begin
  TGlRenderData.gld_scenedrawer.Draw(TGlRenderData.gld_sceneframe.Pitch);
end;

//==============================================================================
//
// gld_PreprocessLevel
//
//==============================================================================
class procedure TGlRenderRoutines.gld_PreprocessLevel;
begin
  if not Assigned(TGlRenderData.gld_drawlist) then
    I_Error('gld_PreprocessLevel(): the draw list is not configured (ComposeEngine was not called)');
  if not Assigned(TGlRenderData.gld_flats) then
    I_Error('gld_PreprocessLevel(): the flat collector is not configured (ComposeEngine was not called)');
  if not Assigned(TGlRenderData.gld_walls) then
    I_Error('gld_PreprocessLevel(): the wall collector is not configured (ComposeEngine was not called)');
  if not Assigned(TGlRenderData.gld_sprites) then
    I_Error('gld_PreprocessLevel(): the sprite collector is not configured (ComposeEngine was not called)');
  if not Assigned(TGlRenderData.gld_wallpainter) then
    I_Error('gld_PreprocessLevel(): the wall painter is not configured (ComposeEngine was not called)');
  if not Assigned(TGlRenderData.gld_flatpainter) then
    I_Error('gld_PreprocessLevel(): the flat painter is not configured (ComposeEngine was not called)');
  if not Assigned(TGlRenderData.gld_spritepainter) then
    I_Error('gld_PreprocessLevel(): the sprite painter is not configured (ComposeEngine was not called)');
  if not Assigned(TGlRenderData.gld_lightsorter) then
    I_Error('gld_PreprocessLevel(): the light sorter is not configured (ComposeEngine was not called)');
  if not Assigned(TGlRenderData.gld_lightpainter) then
    I_Error('gld_PreprocessLevel(): the light painter is not configured (ComposeEngine was not called)');
  if not Assigned(TGlRenderData.gld_scenedrawer) then
    I_Error('gld_PreprocessLevel(): the scene drawer is not configured (ComposeEngine was not called)');
  if not Assigned(TGlRenderData.gld_sceneframe) then
    I_Error('gld_PreprocessLevel(): the scene frame is not configured (ComposeEngine was not called)');

  if not Assigned(TGlRenderData.gld_levelpreprocessor) then
    I_Error('gld_PreprocessLevel(): the level preprocessor is not configured (ComposeEngine was not called)');

  TGlRenderData.gld_levelpreprocessor.Preprocess(TGlRenderData.gld_flatcarver, TGlRenderData.gld_sectorpreprocessor);
end;

//==============================================================================
//
// gld_CleanMemory
//
//==============================================================================
class procedure TGlRenderRoutines.gld_CleanMemory;
begin
  TEngineGlShutdown.CleanMemory;
end;

//==============================================================================
//
// R_ShutDownOpenGL
//
//==============================================================================
class procedure TGlRenderRoutines.R_ShutDownOpenGL;
begin
  TEngineGlShutdown.ShutDown(TGlRenderData.gl_dynlights);
end;
initialization

finalization
  gld_ConfigureSceneFrame(nil);
  gld_ConfigureLevelPreprocessor(nil);
  gld_ConfigureInitializer(nil);
  // the collectors use the draw list: they go first
  gld_ConfigureSpriteCollector(nil);
  gld_ConfigureSceneDrawer(nil);
  gld_ConfigureLightPainter(nil);
  gld_ConfigureLightSorter(nil);
  gld_ConfigureSpritePainter(nil);
  gld_ConfigureFlatPainter(nil);
  gld_ConfigureWallPainter(nil);
  gld_ConfigureWallCollector(nil);
  gld_ConfigureFlatCollector(nil);
  gld_ConfigureDrawList(nil);

end.
