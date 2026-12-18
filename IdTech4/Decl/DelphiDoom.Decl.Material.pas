{******************************************************************************}
{                                                                              }
{  DelphiDoom: declaration manager - TDeclMaterial, the "material" declaration }
{                                                                              }
{  Port of the material of Doom 3 (id Software, GPL v3):                       }
{  renderer\Material.h, Material.cpp. Copyright (C) 1999-2011 id Software LLC, }
{  a ZeniMax Media company.                                                    }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Decl.Material;

interface

uses
  System.SysUtils, DelphiDoom.Decl.Intf, DelphiDoom.Decl.Base, DelphiDoom.Decl.Material.Types,
  DelphiDoom.Decl.Material.Intf, DelphiDoom.Decl.Material.Data;

type
  /// <summary>
  ///   <c>name { ... }</c> of a <c>.mtr</c> file (idMaterial). The data is read through
  ///   <c>IDeclMaterial</c> and <c>IMaterialRegisters</c>. A material with an error is replaced by the default
  ///   material (one stage, <c>blend blend / map _default</c>) and the parse says false. A name without a
  ///   definition gets the implicit material that blends the image of the same name.
  ///   <para><c>Save</c> and <c>ReloadImages</c> are <c>IMaterialPersistence</c> (the images go to an injected
  ///   <c>IMaterialImageReloader</c>). Not ported: loading images, cinematics, guis and programs (they are
  ///   named), the reference counting of images, <c>CinematicLength</c> and the other cinematic calls.</para>
  /// </summary>
  TDeclMaterial = class(TDecl, IDeclMaterial, IMaterialRegisters, IMaterialPersistence)
  strict private
    FNamer: IMaterialImageNamer;
    FOptions: TMaterialOptions;
    FData: TMaterialData;
    function FirstStageImageName(const AStage: TMaterialStage): AnsiString;
  public
    /// <summary>
    ///   Makes an empty material that names its images through the given namer
    /// </summary>
    /// <param name="ANamer">
    ///   Reads image programs from the lexer; if it is nil an <c>EDeclMaterialException</c> is raised.
    /// </param>
    /// <param name="AOptions">Engine switches that change the parse, such as <c>UseConstantMaterials</c>.</param>
    constructor Create(const ANamer: IMaterialImageNamer; const AOptions: TMaterialOptions);
    destructor Destroy; override;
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
    /// <summary>The index of the first stage that is a bump (normal map) stage, -1 if there is none</summary>
    function GetBumpStageIndex: Integer;
    /// <summary>True if the material draws anything: it has stages, a per-entity gui or a global gui</summary>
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
    /// <summary>
    ///   The image of the <c>lightFalloffImage</c> keyword as the canonical text of its image program, '' if
    ///   none
    /// </summary>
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
    /// <summary>
    ///   The <c>SURFTYPE_*</c> value (what the surface is made of, for footsteps and impacts): the surface
    ///   flags masked with <c>SURF_TYPE_MASK</c>
    /// </summary>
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
    /// <summary>
    ///   The table of a turbulent deform (or the particle of a particle deform); nil for the other deforms
    /// </summary>
    function GetDeformDecl: IDecl;
    /// <summary>
    ///   The texgen of the first stage that is not explicit; <c>Explicit</c> if no stage has one (a surface
    ///   can only have one texgen for all its stages)
    /// </summary>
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
    /// <summary>
    ///   The image the map editor shows: the name from <c>qer_editorimage</c> if given, else the image of the
    ///   first diffuse stage, else that of the first stage, else <c>_default</c>
    /// </summary>
    function GetEditorImageName: AnsiString;
    /// <summary>
    ///   0 if the material has no per-entity gui, else 1, 2 or 3 for <c>guisurf entity</c>, <c>entity2</c> or
    ///   <c>entity3</c>
    /// </summary>
    function GetEntityGui: Integer;
    /// <summary>
    ///   The gui named by a global <c>guisurf</c>, '' for <c>guisurf entity</c> or no gui; the gui is not
    ///   loaded
    /// </summary>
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
    /// <summary>
    ///   The image of stage 0 for the renderer: the canonical name, or <c>_scratch</c> when there are no
    ///   stages or the first stage has no image
    /// </summary>
    function ImageName: AnsiString;
    /// <summary>The number of expression registers, constants and temporaries included; 0 before the parse</summary>
    function GetNumRegisters: Integer;
    /// <summary>The number of operations that compute the registers, in the order they run</summary>
    function GetNumOps: Integer;
    /// <summary>
    ///   A copy of the operation at the index; the index is not range checked
    /// </summary>
    /// <param name="AIndex">Zero-based index of the operation.</param>
    function GetOp(const AIndex: Integer): TMaterialOp;
    /// <summary>
    ///   The value the parse gave to a register: the constants as written, 0 for the predefined registers and
    ///   the temporaries; the index is not range checked
    /// </summary>
    /// <param name="AIndex">Zero-based register index.</param>
    function GetParsedRegister(const AIndex: Integer): Single;
    /// <summary>
    ///   Resizes <c>ARegisters</c> and fills it by running the operations over the parsed constants and
    ///   <c>AInput</c>; makes a <c>TMaterialExpressionEvaluator</c> for the call, so table operations use the
    ///   finder of the manager
    /// </summary>
    /// <param name="ARegisters">The registers to fill.</param>
    /// <param name="AInput">The time, parameters and sound level that the expressions read.</param>
    procedure EvaluateRegisters(var ARegisters: TArray<Single>; const AInput: TMaterialEvaluationInput);
    /// <summary>
    ///   The registers already computed when the material reads no time, parameter, global or sound; nil when
    ///   it does or when <c>UseConstantMaterials</c> is off
    /// </summary>
    function ConstantRegisters: TArray<Single>;
    /// <summary>
    ///   idMaterial::Save: writes the text of the material to its source file with
    ///   <c>ReplaceSourceFileText</c>; the file name is ignored (as the original does not use it either)
    /// </summary>
    /// <param name="AFileName">Unused.</param>
    /// <returns>False if the file could not be written.</returns>
    function Save(const AFileName: string = ''): Boolean;
    /// <summary>
    ///   idMaterial::ReloadImages: for each stage in order, hands the fragment program images (if the stage
    ///   has a program) or the texture image (if it has one) to the reloader; an <c>EArgumentNilException</c>
    ///   when the reloader is nil
    /// </summary>
    /// <param name="AReloader">Loads the images.</param>
    /// <param name="AForce">True to reload even if the file did not change.</param>
    procedure ReloadImages(const AReloader: IMaterialImageReloader; const AForce: Boolean);
    function SetDefaultText: Boolean; override;
    function DefaultDefinition: AnsiString; override;
    function Parse(const AText: AnsiString): Boolean; override;
    procedure FreeData; override;
    function Size: NativeInt; override;
    /// <summary>Writes the registers and the operations of the material to the log (idMaterial::Print)</summary>
    procedure Print; override;
  end;

implementation

uses
  DelphiDoom.IdLib.Core.Intf, DelphiDoom.IdLib.Text.Lexer, DelphiDoom.Decl.Types,
  DelphiDoom.Decl.Material.Parser, DelphiDoom.Decl.Material.Evaluator, DelphiDoom.Decl.Material.ImageNames;

const
  SStageOfMaterialIt = 'stage %d of material ''%s'' (it has %d)';
  SAMaterialNeedsAReaderOfImagePrograms = 'a material needs a reader of image programs';
  OP_NAMES: array[TMaterialOpType] of string = ('OP_TYPE_ADD', 'OP_TYPE_SUBTRACT', 'OP_TYPE_MULTIPLY',
    'OP_TYPE_DIVIDE', 'OP_TYPE_MOD', 'OP_TYPE_TABLE', 'OP_TYPE_GT', 'OP_TYPE_GE', 'OP_TYPE_LT', 'OP_TYPE_LE',
    'OP_TYPE_EQ', 'OP_TYPE_NE', 'OP_TYPE_AND', 'OP_TYPE_OR', 'OP_TYPE_SOUND');

{ TDeclMaterial }

constructor TDeclMaterial.Create(const ANamer: IMaterialImageNamer; const AOptions: TMaterialOptions);
begin
  inherited Create;
  if not Assigned(ANamer) then
    raise EDeclMaterialException.Create(SAMaterialNeedsAReaderOfImagePrograms);
  FNamer := ANamer;
  FOptions := AOptions;
  FData := TMaterialData.Create;
end;

destructor TDeclMaterial.Destroy;
begin
  FData.Free;
  inherited Destroy;
end;

function TDeclMaterial.GetNumStages: Integer;
begin
  Result := Length(FData.Stages);
end;

function TDeclMaterial.Save(const AFileName: string): Boolean;
begin
  Result := ReplaceSourceFileText;
end;

procedure TDeclMaterial.ReloadImages(const AReloader: IMaterialImageReloader; const AForce: Boolean);
var
  LStage: TMaterialStage;
  LIndex: Integer;
begin
  if not Assigned(AReloader) then
    raise EArgumentNilException.Create('TDeclMaterial.ReloadImages: the reloader is nil');
  for LStage in FData.Stages do
    if LStage.HasNewStage then
    begin
      for LIndex := 0 to LStage.NewStage.NumFragmentImages - 1 do
        if LStage.NewStage.FragmentImages[LIndex].Name <> '' then
          AReloader.ReloadImage(LStage.NewStage.FragmentImages[LIndex], AForce);
    end
    else if LStage.Texture.HasImage then
      AReloader.ReloadImage(LStage.Texture.Image, AForce);
end;

function TDeclMaterial.GetStage(const AIndex: Integer): TMaterialStage;
begin
  if (AIndex < 0) or (AIndex >= Length(FData.Stages)) then
    raise EDeclMaterialException.CreateFmt(SStageOfMaterialIt,
      [AIndex, string(GetName), Length(FData.Stages)]);
  Result := FData.Stages[AIndex];
end;

function TDeclMaterial.GetBumpStageIndex: Integer;
begin
  for Result := 0 to High(FData.Stages) do
    if FData.Stages[Result].Lighting = TMaterialLighting.Bump then
      Exit;
  Result := -1;
end;

function TDeclMaterial.IsDrawn: Boolean;
begin
  Result := (Length(FData.Stages) > 0) or (FData.EntityGui <> 0) or FData.HasGlobalGui;
end;

function TDeclMaterial.HasAmbient: Boolean;
begin
  Result := FData.NumAmbientStages > 0;
end;

function TDeclMaterial.HasGui: Boolean;
begin
  Result := (FData.EntityGui <> 0) or FData.HasGlobalGui;
end;

function TDeclMaterial.HasSubview: Boolean;
begin
  Result := FData.HasSubview;
end;

function TDeclMaterial.SurfaceCastsShadow: Boolean;
begin
  Result := TestMaterialFlag(MF_FORCESHADOWS) or not TestMaterialFlag(MF_NOSHADOWS);
end;

function TDeclMaterial.ReceivesFog: Boolean;
begin
  Result := IsDrawn and (not FData.NoFog) and (FData.Coverage <> TMaterialCoverage.Translucent);
end;

function TDeclMaterial.ReceivesLighting: Boolean;
begin
  Result := FData.NumAmbientStages <> Length(FData.Stages);
end;

function TDeclMaterial.ReceivesLightingOnBackSides: Boolean;
begin
  Result := (FData.MaterialFlags and (MF_NOSELFSHADOW or MF_NOSHADOWS)) <> 0;
end;

function TDeclMaterial.ShouldCreateBackSides: Boolean;
begin
  Result := FData.ShouldCreateBackSides;
end;

function TDeclMaterial.UseUnsmoothedTangents: Boolean;
begin
  Result := FData.UnsmoothedTangents;
end;

function TDeclMaterial.AllowOverlays: Boolean;
begin
  Result := FData.AllowOverlays;
end;

function TDeclMaterial.Coverage: TMaterialCoverage;
begin
  Result := FData.Coverage;
end;

function TDeclMaterial.HasHigherDmapPriority(const AOther: IDeclMaterial): Boolean;
begin
  Result := (IsDrawn and not AOther.IsDrawn) or (Coverage < AOther.Coverage);
end;

function TDeclMaterial.IsDiscrete: Boolean;
begin
  Result := (FData.EntityGui <> 0) or FData.HasGlobalGui or (FData.Deform <> TMaterialDeform.None)
    or (FData.Sort = SS_SUBVIEW) or ((FData.SurfaceFlags and SURF_DISCRETE) <> 0);
end;

function TDeclMaterial.NoFragment: Boolean;
begin
  Result := (FData.SurfaceFlags and SURF_NOFRAGMENT) <> 0;
end;

function TDeclMaterial.IsFogLight: Boolean;
begin
  Result := FData.FogLight;
end;

function TDeclMaterial.IsBlendLight: Boolean;
begin
  Result := FData.BlendLight;
end;

function TDeclMaterial.IsAmbientLight: Boolean;
begin
  Result := FData.AmbientLight;
end;

function TDeclMaterial.LightCastsShadows: Boolean;
begin
  Result := TestMaterialFlag(MF_FORCESHADOWS) or
    ((not FData.FogLight) and (not FData.AmbientLight) and (not FData.BlendLight) and
    (not TestMaterialFlag(MF_NOSHADOWS)));
end;

function TDeclMaterial.LightEffectsBackSides: Boolean;
begin
  Result := FData.FogLight or FData.AmbientLight or FData.BlendLight;
end;

function TDeclMaterial.GetLightFalloffImageName: AnsiString;
begin
  Result := FData.LightFalloffImageName;
end;

function TDeclMaterial.GetRenderBump: AnsiString;
begin
  Result := FData.RenderBump;
end;

procedure TDeclMaterial.SetMaterialFlag(const AFlag: Integer);
begin
  FData.MaterialFlags := FData.MaterialFlags or AFlag;
end;

procedure TDeclMaterial.ClearMaterialFlag(const AFlag: Integer);
begin
  FData.MaterialFlags := FData.MaterialFlags and not AFlag;
end;

function TDeclMaterial.TestMaterialFlag(const AFlag: Integer): Boolean;
begin
  Result := (FData.MaterialFlags and AFlag) <> 0;
end;

function TDeclMaterial.GetContentFlags: Integer;
begin
  Result := FData.ContentFlags;
end;

function TDeclMaterial.GetSurfaceFlags: Integer;
begin
  Result := FData.SurfaceFlags;
end;

function TDeclMaterial.GetSurfaceType: Integer;
begin
  Result := FData.SurfaceFlags and SURF_TYPE_MASK;
end;

function TDeclMaterial.GetDescription: AnsiString;
begin
  Result := FData.Description;
end;

function TDeclMaterial.GetSort: Single;
begin
  Result := FData.Sort;
end;

procedure TDeclMaterial.SetSort(const ASort: Single);
begin
  FData.Sort := ASort;
end;

function TDeclMaterial.Deform: TMaterialDeform;
begin
  Result := FData.Deform;
end;

function TDeclMaterial.GetDeformRegister(const AIndex: Integer): Integer;
begin
  Result := FData.DeformRegisters[AIndex];
end;

function TDeclMaterial.GetDeformDecl: IDecl;
begin
  Result := FData.DeformDecl;
end;

function TDeclMaterial.Texgen: TMaterialTexgen;
var
  LStage: TMaterialStage;
begin
  for LStage in FData.Stages do
    if LStage.Texture.Texgen <> TMaterialTexgen.Explicit then
      Exit(LStage.Texture.Texgen);
  Result := TMaterialTexgen.Explicit;
end;

function TDeclMaterial.GetTexGenRegister(const AIndex: Integer): Integer;
begin
  Result := FData.TexGenRegisters[AIndex];
end;

function TDeclMaterial.GetCullType: TMaterialCullType;
begin
  Result := FData.CullType;
end;

function TDeclMaterial.GetEditorAlpha: Single;
begin
  Result := FData.EditorAlpha;
end;

function TDeclMaterial.FirstStageImageName(const AStage: TMaterialStage): AnsiString;
begin
  if AStage.Texture.HasImage then
    Result := TMaterialImageNames.ResolvedName(AStage.Texture.Image.Name)
  else
    Result := '_default';
end;

function TDeclMaterial.GetEditorImageName: AnsiString;
var
  LIndex: Integer;
begin
  // look for an explicit one
  if FData.EditorImageName <> '' then
    Exit(TMaterialImageNames.ResolvedName(FData.EditorImageName));
  if Length(FData.Stages) = 0 then
    Exit('_default');
  // first check for a diffuse image, then use the first
  for LIndex := 0 to High(FData.Stages) do
    if FData.Stages[LIndex].Lighting = TMaterialLighting.Diffuse then
      Exit(FirstStageImageName(FData.Stages[LIndex]));
  Result := FirstStageImageName(FData.Stages[0]);
end;

function TDeclMaterial.GetEntityGui: Integer;
begin
  Result := FData.EntityGui;
end;

function TDeclMaterial.GetGuiName: AnsiString;
begin
  Result := FData.GuiName;
end;

function TDeclMaterial.GetDecalInfo: TMaterialDecalInfo;
begin
  Result := FData.DecalInfo;
end;

function TDeclMaterial.Spectrum: Integer;
begin
  Result := FData.Spectrum;
end;

function TDeclMaterial.GetPolygonOffset: Single;
begin
  Result := FData.PolygonOffset;
end;

function TDeclMaterial.GetSurfaceArea: Single;
begin
  Result := FData.SurfaceArea;
end;

procedure TDeclMaterial.AddToSurfaceArea(const AArea: Single);
begin
  FData.SurfaceArea := FData.SurfaceArea + AArea;
end;

function TDeclMaterial.SuppressInSubview: Boolean;
begin
  Result := FData.SuppressInSubview;
end;

function TDeclMaterial.IsPortalSky: Boolean;
begin
  Result := FData.PortalSky;
end;

function TDeclMaterial.ImageName: AnsiString;
begin
  if (Length(FData.Stages) = 0) or (not FData.Stages[0].Texture.HasImage) then
    Result := '_scratch'
  else
    Result := TMaterialImageNames.ResolvedName(FData.Stages[0].Texture.Image.Name);
end;

function TDeclMaterial.GetNumRegisters: Integer;
begin
  Result := Length(FData.ExpressionRegisters);
end;

function TDeclMaterial.GetNumOps: Integer;
begin
  Result := Length(FData.Ops);
end;

function TDeclMaterial.GetOp(const AIndex: Integer): TMaterialOp;
begin
  Result := FData.Ops[AIndex];
end;

function TDeclMaterial.GetParsedRegister(const AIndex: Integer): Single;
begin
  Result := FData.ExpressionRegisters[AIndex];
end;

procedure TDeclMaterial.EvaluateRegisters(var ARegisters: TArray<Single>;
  const AInput: TMaterialEvaluationInput);
var
  LEvaluator: TMaterialExpressionEvaluator;
begin
  LEvaluator := TMaterialExpressionEvaluator.Create(GetFinder);
  try
    LEvaluator.Evaluate(FData.ExpressionRegisters, FData.Ops, AInput, ARegisters);
  finally
    LEvaluator.Free;
  end;
end;

function TDeclMaterial.ConstantRegisters: TArray<Single>;
begin
  if FOptions.UseConstantMaterials then
    Result := FData.ConstantRegisters
  else
    Result := nil;
end;

function TDeclMaterial.SetDefaultText: Boolean;
begin
  // the original tests for an image file with this name and, as that test is commented out, always generates
  SetText(AnsiString(Format('material %s // IMPLICITLY GENERATED'#10'{'#10'{'#10'blend blend'#10'colored'#10
    + 'map "%s"'#10'clamp'#10'}'#10'}'#10, [string(GetName), string(GetName)])));
  Result := True;
end;

function TDeclMaterial.DefaultDefinition: AnsiString;
begin
  Result := '{'#10#9'{'#10#9#9'blend'#9'blend'#10#9#9'map'#9#9'_default'#10#9'}'#10'}';
end;

function TDeclMaterial.Parse(const AText: AnsiString): Boolean;
var
  LSource: TIdLexer;
  LParser: TMaterialParser;
  LParsed: Boolean;
begin
  LSource := OpenLexer(AText);
  try
    LParser := TMaterialParser.Create(GetName, GetLog, GetFinder, FNamer, FOptions);
    try
      LParsed := LParser.Parse(LSource, FData);
    finally
      LParser.Free;
    end;
  finally
    LSource.Free;
  end;
  // an error: the material falls back to the default one (and parses it)
  if not LParsed then
    MakeDefault;
  Result := LParsed;
end;

procedure TDeclMaterial.FreeData;
begin
  FData.Reset;
end;

function TDeclMaterial.Size: NativeInt;
begin
  Result := InstanceSize;
end;

procedure TDeclMaterial.Print;
var
  LIndex: Integer;
  LOp: TMaterialOp;
  LLog: IIdLibLog;
  LDecl: IDecl;
  LFormat: TFormatSettings;
begin
  LLog := GetLog;
  if not Assigned(LLog) then
    Exit;
  LFormat := TFormatSettings.Invariant;
  for LIndex := EXP_REG_NUM_PREDEFINED to GetNumRegisters - 1 do
    LLog.Printf(Format('register %d: %.6f'#10, [LIndex, FData.ExpressionRegisters[LIndex]], LFormat));
  LLog.Printf(#10);
  for LOp in FData.Ops do
    if LOp.OpType = TMaterialOpType.Table then
    begin
      LDecl := GetFinder.DeclByIndex(DECL_TABLE, LOp.A);
      LLog.Printf(Format('%d = %s[ %d ]'#10, [LOp.C, string(LDecl.GetName), LOp.B]));
    end
    else
      LLog.Printf(Format('%d = %d %s %d'#10, [LOp.C, LOp.A, OP_NAMES[LOp.OpType], LOp.B]));
end;

end.
