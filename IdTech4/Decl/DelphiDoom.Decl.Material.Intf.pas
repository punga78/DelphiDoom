{******************************************************************************}
{                                                                              }
{  DelphiDoom: declaration manager - interfaces of the material                }
{                                                                              }
{  Port of the material of Doom 3 (id Software, GPL v3):                       }
{  renderer\Material.h. Copyright (C) 1999-2011 id Software LLC, a ZeniMax     }
{  Media company.                                                              }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Decl.Material.Intf;

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Text.Lexer, DelphiDoom.Decl.Intf, DelphiDoom.Decl.Material.Types;

type
  /// <summary>
  ///   Reads one image program from a lexer that is in the middle of a material and gives its canonical text
  ///   (<c>R_ParsePastImageProgram</c>); the images are not loaded. The implementation over the interpreter of
  ///   <c>Framework\Formati\Imaging</c> is <c>TMaterialImageProgramNamer</c>.
  /// </summary>
  IMaterialImageNamer = interface
    ['{7A3B2C10-5D4E-4F61-9A72-8B1C0D3E4F01}']
    /// <summary>
    ///   Skips the image program that starts at the next token of the lexer and returns its canonical text
    ///   (R_ParsePastImageProgram); no image is loaded
    /// </summary>
    /// <param name="ALexer">A lexer positioned just before the program.</param>
    function ParsePastImageProgram(const ALexer: TIdLexer): AnsiString;
  end;

  /// <summary>
  ///   What a material is (idMaterial): stages, flags, sort, deform, decal info. Get it with
  ///   <c>Supports(Decl, IDeclMaterial, Material)</c>. The images are named, never loaded.
  /// </summary>
  IDeclMaterial = interface
    ['{7A3B2C10-5D4E-4F61-9A72-8B1C0D3E4F02}']
    /// <summary>
    ///   The number of stages (idMaterial::GetNumStages), 0 for a material that only has a gui or nothing
    /// </summary>
    function GetNumStages: Integer;
    /// <summary>
    ///   A copy of the stage at the index; an <c>EDeclMaterialException</c> naming the material when the
    ///   index is out of range
    /// </summary>
    /// <param name="AIndex">Zero-based index of the stage.</param>
    function GetStage(const AIndex: Integer): TMaterialStage;
    /// <summary>The index of the first bump stage, -1 if there is none</summary>
    function GetBumpStageIndex: Integer;
    /// <summary>True if the material draws anything at all (stages or a gui)</summary>
    function IsDrawn: Boolean;
    /// <summary>True if at least one stage is an ambient (unlit) stage</summary>
    function HasAmbient: Boolean;
    /// <summary>
    ///   True if the material has a gui, either per entity (<c>guisurf entity</c>) or global (<c>guisurf
    ///   name</c>)
    /// </summary>
    function HasGui: Boolean;
    /// <summary>
    ///   True if the sort is <c>SS_SUBVIEW</c> or a stage uses a dynamic image (mirror, remote render or xray
    ///   view)
    /// </summary>
    function HasSubview: Boolean;
    /// <summary>
    ///   True if a surface of this material casts shadows: <c>MF_FORCESHADOWS</c> is set or
    ///   <c>MF_NOSHADOWS</c> is not
    /// </summary>
    function SurfaceCastsShadow: Boolean;
    /// <summary>True if the material is drawn, has no <c>noFog</c> and is not translucent</summary>
    function ReceivesFog: Boolean;
    /// <summary>True if at least one stage is not ambient, i.e. lights can add to the surface</summary>
    function ReceivesLighting: Boolean;
    /// <summary>True if <c>MF_NOSELFSHADOW</c> or <c>MF_NOSHADOWS</c> is set, so the back side can be lit</summary>
    function ReceivesLightingOnBackSides: Boolean;
    /// <summary>
    ///   True if a two-sided material had lit or texgen stages: its culling was changed to front sided and
    ///   the back sides must be created as geometry, so both get proper tangents
    /// </summary>
    function ShouldCreateBackSides: Boolean;
    /// <summary>
    ///   True if the <c>unsmoothedTangents</c> keyword was given: tangents are not averaged between triangles
    /// </summary>
    function UseUnsmoothedTangents: Boolean;
    /// <summary>
    ///   True if decals and damage overlays may be drawn on the surface: forced by <c>forceOverlays</c>, else
    ///   only for a drawn, opaque material without the impact-less surface flag; <c>noOverlays</c> turns it
    ///   off
    /// </summary>
    function AllowOverlays: Boolean;
    /// <summary>
    ///   How much of the surface the material hides: opaque, perforated or translucent; <c>Bad</c> for a
    ///   material that has not been parsed
    /// </summary>
    function Coverage: TMaterialCoverage;
    /// <summary>
    ///   True if this material wins over the other when the map compiler merges coincident surfaces: it is
    ///   drawn and the other is not, or its coverage is lower (more opaque)
    /// </summary>
    /// <param name="AOther">The material to compare with.</param>
    function HasHigherDmapPriority(const AOther: IDeclMaterial): Boolean;
    /// <summary>
    ///   True if the surface is not to be merged with others by the map compiler: it has a gui, a deform, the
    ///   subview sort or <c>SURF_DISCRETE</c>
    /// </summary>
    function IsDiscrete: Boolean;
    /// <summary>True if <c>SURF_NOFRAGMENT</c> is set (the <c>nofragment</c> surface parameter)</summary>
    function NoFragment: Boolean;
    /// <summary>True for a fog light (<c>fogLight</c>)</summary>
    function IsFogLight: Boolean;
    /// <summary>True for a blend light (<c>blendLight</c>)</summary>
    function IsBlendLight: Boolean;
    /// <summary>True for an ambient light (<c>ambientLight</c>)</summary>
    function IsAmbientLight: Boolean;
    /// <summary>
    ///   True if a light of this material casts shadows: <c>MF_FORCESHADOWS</c> is set, or it is neither a
    ///   fog, ambient nor blend light and <c>MF_NOSHADOWS</c> is not set
    /// </summary>
    function LightCastsShadows: Boolean;
    /// <summary>True for a fog, ambient or blend light: it also lights the back sides of surfaces</summary>
    function LightEffectsBackSides: Boolean;
    /// <summary>The image of "lightFalloffImage", '' if none</summary>
    function GetLightFalloffImageName: AnsiString;
    /// <summary>
    ///   The arguments of the <c>renderbump</c> keyword (the map compiler's normal map job), '' if none
    /// </summary>
    function GetRenderBump: AnsiString;
    /// <summary>
    ///   Sets the bits of an <c>MF_*</c> mask in the material flags
    /// </summary>
    /// <param name="AFlag">One or more <c>MF_*</c> bits.</param>
    procedure SetMaterialFlag(const AFlag: Integer);
    /// <summary>
    ///   Clears the bits of an <c>MF_*</c> mask in the material flags
    /// </summary>
    /// <param name="AFlag">One or more <c>MF_*</c> bits.</param>
    procedure ClearMaterialFlag(const AFlag: Integer);
    /// <summary>
    ///   True if any of the <c>MF_*</c> bits is set
    /// </summary>
    /// <param name="AFlag">One or more <c>MF_*</c> bits.</param>
    function TestMaterialFlag(const AFlag: Integer): Boolean;
    /// <summary>
    ///   The <c>CONTENTS_*</c> mask of the surface parameters (solid, water, ...); <c>CONTENTS_SOLID</c> by
    ///   default
    /// </summary>
    function GetContentFlags: Integer;
    /// <summary>
    ///   The <c>SURF_*</c> mask of the surface parameters, with the surface type in the bits of
    ///   <c>SURF_TYPE_MASK</c>
    /// </summary>
    function GetSurfaceFlags: Integer;
    /// <summary>SURFTYPE_*: the surface flags masked with SURF_TYPE_MASK</summary>
    function GetSurfaceType: Integer;
    /// <summary>The text of the <c>description</c> keyword, <c>&lt;none&gt;</c> by default</summary>
    function GetDescription: AnsiString;
    /// <summary>
    ///   The draw order: <c>SS_*</c> value (negative for the special ones, <c>SS_BAD</c> = -1 before the
    ///   parse); lower is drawn first
    /// </summary>
    function GetSort: Single;
    /// <summary>
    ///   Overrides the draw order (idMaterial::SetSort)
    /// </summary>
    /// <param name="ASort">The new <c>SS_*</c> value.</param>
    procedure SetSort(const ASort: Single);
    /// <summary>
    ///   The kind of vertex deformation (sprite, tube, flare, expand, move, turbulent, eyeball, particle);
    ///   <c>None</c> if there is none
    /// </summary>
    function Deform: TMaterialDeform;
    /// <summary>
    ///   The expression register of a parameter of the deform (the size, amount or turbulence terms); the
    ///   index is not range checked
    /// </summary>
    /// <param name="AIndex">0..3.</param>
    function GetDeformRegister(const AIndex: Integer): Integer;
    /// <summary>The table or the particle of a turbulent, particle or particle2 deform; nil otherwise</summary>
    function GetDeformDecl: IDecl;
    /// <summary>The texgen of the first stage that has one (a surface has only one for all its stages)</summary>
    function Texgen: TMaterialTexgen;
    /// <summary>
    ///   The expression register of a parameter of the first texgen stage (the wobbleSky terms); the index is
    ///   not range checked
    /// </summary>
    /// <param name="AIndex">0..<c>MAX_TEXGEN_REGISTERS</c> - 1.</param>
    function GetTexGenRegister(const AIndex: Integer): Integer;
    /// <summary>Which faces are culled: front sided (the default), back sided or two sided</summary>
    function GetCullType: TMaterialCullType;
    /// <summary>The opacity of the surface in the map editor (<c>qer_editoralpha</c>), 1 by default</summary>
    function GetEditorAlpha: Single;
    /// <summary>The name given in "qer_editorimage", or the image of the first diffuse stage, or the first stage, else _default</summary>
    function GetEditorImageName: AnsiString;
    /// <summary>
    ///   0 if the material has no per-entity gui, else 1, 2 or 3 for <c>guisurf entity</c>, <c>entity2</c> or
    ///   <c>entity3</c>
    /// </summary>
    function GetEntityGui: Integer;
    /// <summary>The gui named by "guisurf" ('' for "guisurf entity" or none); the gui is not loaded</summary>
    function GetGuiName: AnsiString;
    /// <summary>
    ///   The <c>decalInfo</c> record: the stay and fade times in milliseconds and the start and end colors
    /// </summary>
    function GetDecalInfo: TMaterialDecalInfo;
    /// <summary>
    ///   The number given to <c>spectrum</c>, 0 by default: the surface is only visible to lights of the same
    ///   spectrum (0 is seen by every light)
    /// </summary>
    function Spectrum: Integer;
    /// <summary>
    ///   The offset of the <c>polygonOffset</c> keyword: 1 if no value was given, 0 if the keyword is not
    ///   present
    /// </summary>
    function GetPolygonOffset: Single;
    /// <summary>
    ///   The total area of the surfaces that use the material, in square units; it feeds the
    ///   <c>listSurfaceAreas</c> command
    /// </summary>
    function GetSurfaceArea: Single;
    /// <summary>
    ///   Adds to the total area of the surfaces that use the material
    /// </summary>
    /// <param name="AArea">The area to add, in square units.</param>
    procedure AddToSurfaceArea(const AArea: Single);
    /// <summary>
    ///   True if the <c>suppressInSubview</c> keyword was given: the surface is not drawn in a mirror or
    ///   remote view
    /// </summary>
    function SuppressInSubview: Boolean;
    /// <summary>True if the <c>portalSky</c> keyword was given: the surface shows the sky portal</summary>
    function IsPortalSky: Boolean;
    /// <summary>The image of stage 0 for the renderer, "_scratch" without stages or without an image</summary>
    function ImageName: AnsiString;
  end;

  /// <summary>
  ///   What the renderer does for <c>idImage::Reload( false, force )</c>: the images are only named in
  ///   <c>IdTech4\Decl</c>, so the material hands each image of its stages to the one that can load them.
  /// </summary>
  IMaterialImageReloader = interface
    ['{7A3B2C10-5D4E-4F61-9A72-8B1C0D3E4F04}']
    /// <summary>
    ///   Reloads one image from disk (idImage::Reload)
    /// </summary>
    /// <param name="AImage">The image and the way it is loaded.</param>
    /// <param name="AForce">True to reload even if the file did not change.</param>
    procedure ReloadImage(const AImage: TMaterialImageReference; const AForce: Boolean);
  end;

  /// <summary>
  ///   What <c>idMaterial::Save</c> and <c>ReloadImages</c> do (a different interface from the data of the
  ///   material: ISP). Get it with <c>Supports(Decl, IMaterialPersistence, Persistence)</c>.
  /// </summary>
  IMaterialPersistence = interface
    ['{7A3B2C10-5D4E-4F61-9A72-8B1C0D3E4F05}']
    /// <summary>
    ///   Save: writes the text of the material in its source file (<c>ReplaceSourceFileText</c>; the file name
    ///   that the original takes is not used); false with a warning when the file cannot be written
    /// </summary>
    function Save(const AFileName: string = ''): Boolean;
    /// <summary>
    ///   ReloadImages: for each stage, the images of its fragment program if it has a program, else its image
    ///   (a stage that is a video or a dynamic image has none) go to the reloader, in the order of the stages
    /// </summary>
    procedure ReloadImages(const AReloader: IMaterialImageReloader; const AForce: Boolean);
  end;

  /// <summary>The expression registers of a material and their evaluation (a different interface: ISP)</summary>
  IMaterialRegisters = interface
    ['{7A3B2C10-5D4E-4F61-9A72-8B1C0D3E4F03}']
    /// <summary>The number of expression registers, constants and temporaries included; 0 before the parse</summary>
    function GetNumRegisters: Integer;
    /// <summary>The number of operations that compute the registers, in the order they run</summary>
    function GetNumOps: Integer;
    /// <summary>
    ///   A copy of the operation at the index; the index is not range checked
    /// </summary>
    /// <param name="AIndex">Zero-based index of the operation.</param>
    function GetOp(const AIndex: Integer): TMaterialOp;
    /// <summary>The value the parse gave a register (a constant; the others are 0)</summary>
    function GetParsedRegister(const AIndex: Integer): Single;
    /// <summary>
    ///   Fills <c>ARegisters</c> (resized to <c>GetNumRegisters</c>): the constants, then the parameters of
    ///   <c>AInput</c>, then the operations in order. Division by zero and overflow give infinity (as in C).
    /// </summary>
    procedure EvaluateRegisters(var ARegisters: TArray<Single>; const AInput: TMaterialEvaluationInput);
    /// <summary>
    ///   The registers of a material that only uses constants (no time, parm, global or sound); nil when the
    ///   material is not constant or the option <c>UseConstantMaterials</c> is off
    /// </summary>
    function ConstantRegisters: TArray<Single>;
  end;

implementation

end.
