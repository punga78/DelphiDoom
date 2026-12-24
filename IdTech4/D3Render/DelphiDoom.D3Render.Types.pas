{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - constants, definitions and the error      }
{                                                                              }
{  Port of the constants and structures of RenderWorld.h and                   }
{  RenderWorld_local.h (portalConnection_t, exitPortal_t, renderEntity_t,      }
{  renderLight_t, renderView_t: the parts that the render world reads) of the  }
{  Doom 3 GPL Source Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax  }
{  Media company. This unit is derived from the Doom 3 GPL source code and is  }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.Types;

{$I DelphiDoom.D3Render.inc}

interface

uses
  System.SysUtils, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Mat3, DelphiDoom.Geometry.Plane,
  DelphiDoom.Geometry.Bounds, DelphiDoom.D3Render.ScreenRect;

const
  /// <summary>Bits of the blocking state of a portal (portalConnection_t)</summary>
  D3_PS_BLOCK_NONE = 0;
  D3_PS_BLOCK_VIEW = 1;
  /// <summary>Game map location strings often stop in hallways</summary>
  D3_PS_BLOCK_LOCATION = 2;
  /// <summary>Windows between pressurized and unpressurized areas</summary>
  D3_PS_BLOCK_AIR = 4;
  D3_NUM_PORTAL_ATTRIBUTES = 3;
  D3_PS_BLOCK_ALL = (1 shl D3_NUM_PORTAL_ATTRIBUTES) - 1;

  /// <summary>commonChildrenArea of a node whose children touch more than one area</summary>
  D3_CHILDREN_HAVE_MULTIPLE_AREAS = -2;
  /// <summary>The area number of a solid child (-1 - 0)</summary>
  D3_AREANUM_SOLID = -1;
  /// <summary>Any lightDef or entityDef index above this is an internal error</summary>
  D3_LUDICROUS_INDEX = 10000;
  /// <summary>Past this many planes the portal stack stops cropping the view (still correct, conservative)</summary>
  D3_MAX_PORTAL_PLANES = 20;
  /// <summary>The material of the surfaces that need the portal sky</summary>
  D3_PORTAL_SKY_MATERIAL = 'textures/smf/portal_sky';
  /// <summary>The default of r_znear</summary>
  D3_DEFAULT_ZNEAR = 3.0;
  /// <summary>Number of shader parameters of an entity or a light (MAX_ENTITY_SHADER_PARMS)</summary>
  D3_MAX_ENTITY_SHADER_PARMS = 12;
  /// <summary>
  ///   The shader parameters of a view (MAX_GLOBAL_SHADER_PARMS). The material expressions read only the first eight
  ///   (global0..global7); the parameter <c>D3_SHADERPARM_CINEMATIC_TIME</c> moves the clock of the cinematics
  /// </summary>
  D3_MAX_GLOBAL_SHADER_PARMS = 12;
  /// <summary>
  ///   renderView.shaderParms[11]: added to the time of the view for the cinematic of a stage
  ///   (RB_BindVariableStageImage)
  /// </summary>
  D3_SHADERPARM_CINEMATIC_TIME = 11;
  /// <summary>The guis an entity can have (MAX_RENDERENTITY_GUI)</summary>
  D3_MAX_RENDERENTITY_GUI = 3;

type
  /// <summary>An error of the render world (common->Error of the original)</summary>
  ED3RenderException = class(Exception);

  /// <summary>A 4x4 matrix in the layout of OpenGL (the model matrix of a definition, float[16])</summary>
  TD3Matrix4 = array[0..15] of Single;

  /// <summary>The shader parameters of an entity or a light (shaderParms)</summary>
  TD3ShaderParms = array[0..D3_MAX_ENTITY_SHADER_PARMS - 1] of Single;

  /// <summary>The global shader parameters of a view (renderView.shaderParms[MAX_GLOBAL_SHADER_PARMS])</summary>
  TD3GlobalShaderParms = array[0..D3_MAX_GLOBAL_SHADER_PARMS - 1] of Single;

  /// <summary>
  ///   A joint in model space as the game gives it to an animated model (idJointMat: three rows of rotation with the
  ///   translation in the fourth column, the layout of <c>TMd5JointMat</c>)
  /// </summary>
  TD3JointMat = array[0..11] of Single;

  /// <summary>
  ///   What the render world asks of a model (idRenderModel): its name and the bounds of its surfaces. A model
  ///   built from a .proc area is a static world model
  /// </summary>
  ID3RenderModel = interface
    ['{6C2E1A40-9B3D-4E57-8A1F-2D0B5C7E9A11}']
    /// <summary>The name of the model</summary>
    function Name: AnsiString;
    /// <summary>The bounds of the model in its own space (idRenderModel::Bounds)</summary>
    function Bounds: TGeoBounds;
    /// <summary>A model of an area of the map (_areaN of the .proc)</summary>
    function IsStaticWorldModel: Boolean;
    /// <summary>A surface uses the material of the portal sky</summary>
    function NeedsPortalSky: Boolean;
  end;

  /// <summary>
  ///   A view (the part of renderView_t and viewDef_t that the portal flow reads): eye, axis (forward, left, up),
  ///   fields of view in degrees, the viewport in pixels, the near plane and the id of the view; from the eighth slice
  ///   the parts of viewDef_t a subview sets (scissor, isSubview, isMirror, isXraySubview, the clip plane)
  /// </summary>
  TD3RenderView = record
    ViewOrigin: TGeoVec3;
    ViewAxis: TGeoMat3;
    FovX: Single;
    FovY: Single;
    Viewport: TD3ScreenRect;
    ZNear: Single;
    CramZNear: Boolean;
    ViewId: Integer;
    /// <summary>Where the flood starts (initialViewAreaOrigin; RenderScene sets it to the eye)</summary>
    InitialViewAreaOrigin: TGeoVec3;
    /// <summary>r_usePortals off: everything is in view</summary>
    NoPortals: Boolean;
    /// <summary>The time of the view in milliseconds (renderView.time: the light materials use it)</summary>
    Time: Integer;
    /// <summary>renderView.shaderParms: the globals of the material expressions (ninth slice; zeros by default)</summary>
    ShaderParms: TD3GlobalShaderParms;
    /// <summary>
    ///   <c>Scissor</c> is set (viewDef_t::scissor, inside the viewport); otherwise the scissor is the whole viewport,
    ///   as RenderScene makes it
    /// </summary>
    HasScissor: Boolean;
    Scissor: TD3ScreenRect;
    /// <summary>isSubview: a view made for a surface of another view</summary>
    IsSubview: Boolean;
    /// <summary>isMirror: the culling sense of the triangles is reversed (RenderScene sets it from the axis)</summary>
    IsMirror: Boolean;
    /// <summary>isXraySubview: the view of an xray stage</summary>
    IsXraySubview: Boolean;
    /// <summary>numClipPlanes is 1: <c>ClipPlane</c> (in world space, the positive side is drawn) clips the view</summary>
    HasClipPlane: Boolean;
    ClipPlane: TGeoPlane;
  end;

  /// <summary>
  ///   The part of renderEntity_t that the render world reads. With <c>HasCallback</c> the bounds of the
  ///   definition are <c>Bounds</c> (the conservative bounds of an entity whose model is made late); otherwise
  ///   they are the bounds of <c>Model</c>
  /// </summary>
  TD3RenderEntityParms = record
    Model: ID3RenderModel;
    HasCallback: Boolean;
    Bounds: TGeoBounds;
    Origin: TGeoVec3;
    Axis: TGeoMat3;
    ShaderParms: TD3ShaderParms;
    /// <summary>Suppress the model in the view with this id (0 = none)</summary>
    SuppressSurfaceInViewId: Integer;
    /// <summary>Only allow the model in the view with this id (0 = any)</summary>
    AllowSurfaceInViewId: Integer;
    /// <summary>Update the references even if nothing changed</summary>
    ForceUpdate: Boolean;
    /// <summary>The entity casts no shadow (noShadow)</summary>
    NoShadow: Boolean;
    /// <summary>No shadow in the view with this id (suppressShadowInViewID, 0 = none)</summary>
    SuppressShadowInViewId: Integer;
    /// <summary>No shadow from the light with this id (suppressShadowInLightID, 0 = none)</summary>
    SuppressShadowInLightId: Integer;
    /// <summary>
    ///   The pose of an animated model in model space (joints, numJoints), as the animator of the game gives it; an
    ///   entity with joints is never "the same" as before (the original skips the exact match)
    /// </summary>
    Joints: TArray<TD3JointMat>;
    /// <summary>The skin of the entity (customSkin: the name of a skin declaration; '' none)</summary>
    CustomSkin: AnsiString;
    /// <summary>The material of every drawn surface (customShader: a name; '' none); it wins over the skin</summary>
    CustomShader: AnsiString;
    /// <summary>
    ///   The guis of the entity (gui[MAX_RENDERENTITY_GUI]) by name, '' none: a surface whose material has
    ///   guisurf entity, entity2 or entity3 draws the first, second or third (seventh slice)
    /// </summary>
    Guis: array[0..D3_MAX_RENDERENTITY_GUI - 1] of AnsiString;
    /// <summary>
    ///   remoteRenderView is set (eighth slice): a stage with remoteRenderMap on a surface of the entity renders
    ///   <c>RemoteView</c> (the eye, axis, fields of view and time of the camera; the viewport comes from the crop)
    /// </summary>
    HasRemoteView: Boolean;
    RemoteView: TD3RenderView;
    /// <summary>
    ///   xrayIndex: 0 in every view; 1 not in an xray view; 2 only its interactions in an xray view, its ambient
    ///   surfaces not in a normal one (R_AddModelSurfaces)
    /// </summary>
    XrayIndex: Integer;
    /// <summary>
    ///   referenceShader (ninth slice): a material name, '' none. The colours of its first stage, evaluated with the
    ///   parameters of the entity, are the parameters 0, 1 and 2 of the registers of every surface (a light model and
    ///   its flare take the flashing of the light)
    /// </summary>
    ReferenceShader: AnsiString;
  end;

  /// <summary>
  ///   The part of renderLight_t that the render world reads. A point light is a box of <c>LightRadius</c> around
  ///   the origin, turned by the axis; <c>LightCenter</c> moves the origin of the light (or, with
  ///   <c>Parallel</c>, gives its direction)
  /// </summary>
  TD3RenderLightParms = record
    Origin: TGeoVec3;
    Axis: TGeoMat3;
    PointLight: Boolean;
    Parallel: Boolean;
    NoShadows: Boolean;
    LightRadius: TGeoVec3;
    LightCenter: TGeoVec3;
    Target: TGeoVec3;
    Right: TGeoVec3;
    Up: TGeoVec3;
    Start: TGeoVec3;
    EndPoint: TGeoVec3;
    /// <summary>
    ///   The name of the light material; empty takes lights/defaultPointLight or lights/defaultProjectedLight when
    ///   the world has materials (R_DeriveLightData)
    /// </summary>
    Shader: AnsiString;
    ShaderParms: TD3ShaderParms;
    /// <summary>The light is not in the view with this id (suppressLightInViewID, 0 = none)</summary>
    SuppressLightInViewId: Integer;
    /// <summary>The light is only in the view with this id (allowLightInViewID, 0 = any)</summary>
    AllowLightInViewId: Integer;
    /// <summary>The id an entity can name to suppress its shadow from this light (lightId)</summary>
    LightId: Integer;
    /// <summary>
    ///   The shadow volume dmap made for the static world (prelightModel, "_prelight_NAME" of the .proc); nil if
    ///   none. It is dropped once the light has moved
    /// </summary>
    PrelightModel: ID3RenderModel;
  end;

  /// <summary>A node of the area tree (areaNode_t): a child below zero is the area -1 - child, zero is solid</summary>
  TD3AreaNode = record
    Plane: TGeoPlane;
    Children: array[0..1] of Integer;
    /// <summary>The one area of all the children (solid matches any), or D3_CHILDREN_HAVE_MULTIPLE_AREAS</summary>
    CommonChildrenArea: Integer;
  end;

  /// <summary>An inter-area portal as read from the file: the two areas and the winding seen from the first</summary>
  TD3PortalSource = record
    Area1: Integer;
    Area2: Integer;
    Points: TArray<TGeoVec3>;
  end;

  /// <summary>A portal seen from one of its two areas (exitPortal_t)</summary>
  TD3ExitPortal = record
    Areas: array[0..1] of Integer;
    Points: TArray<TGeoVec3>;
    BlockingBits: Integer;
    PortalHandle: Integer;
  end;

  /// <summary>
  ///   The planes a view goes through (portalStack_t without the chain): the positive side of every plane is
  ///   outside; <c>Rect</c> is the scissor of the stack
  /// </summary>
  TD3PortalStack = record
    NumPortalPlanes: Integer;
    PortalPlanes: array[0..D3_MAX_PORTAL_PLANES] of TGeoPlane;
    Rect: TD3ScreenRect;
  end;

  /// <summary>Called for every area a view reaches, with the stack it reached it through (AddAreaRefs)</summary>
  TD3AreaRefsProc = reference to procedure(const AAreaNum: Integer; const AStack: TD3PortalStack);

  /// <summary>An entity or a light in a view, with the scissor of all the stacks that saw it</summary>
  TD3ViewDef = record
    Handle: Integer;
    ScissorRect: TD3ScreenRect;
  end;

  /// <summary>
  ///   What a view sees (FindViewLightsAndEntities without the models): the area of the eye (-1 outside the world),
  ///   the areas reached through the portals, the screen rectangle of every area, the areas connected to the eye
  ///   through the portals that do not block the view, and the entities and lights that passed the culling, in the
  ///   order they were first reached
  /// </summary>
  TD3ViewResult = record
    AreaNum: Integer;
    Areas: TArray<Integer>;
    AreaScreenRects: TArray<TD3ScreenRect>;
    ConnectedAreas: TArray<Boolean>;
    Entities: TArray<TD3ViewDef>;
    Lights: TArray<TD3ViewDef>;
  end;

implementation

end.
