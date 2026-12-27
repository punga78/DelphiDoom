{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the view that the backend draws                }
{                                                                              }
{  Port of the parts of idDrawVert (DrawVert.h), viewEntity_t, drawSurf_t,     }
{  viewLight_t, viewDef_t and of the render commands (tr_local.h) that the     }
{  commands of the frame, the view and the depth fill read, of the Doom 3 GPL  }
{  Source Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media       }
{  company. This unit is derived from the Doom 3 GPL source code and is        }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.View.Types;

{$I DelphiDoom.D3Backend.inc}
{$SCOPEDENUMS ON}

interface

uses
  DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.Geometry.Plane,
  DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.DrawPass.Types,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.Material.Intf,
  DelphiDoom.D3Backend.Shadow.Types, DelphiDoom.D3Backend.LightParms.Types;

const
  /// <summary>SizeOf(idDrawVert): the stride of the client arrays of the vertex cache</summary>
  D3_DRAW_VERT_SIZE = 60;
  /// <summary>No vertex cache (tri->ambientCache NULL)</summary>
  D3_NO_VERTEX_CACHE = 0;
  /// <summary>No space yet (backEnd.currentSpace NULL)</summary>
  D3_NO_SPACE = -1;

type
  /// <summary>
  ///   idDrawVert as the vertex cache keeps it: position, texture coordinates, normal, the two tangents and the color,
  ///   60 bytes without padding, the same at 32 and 64 bit
  /// </summary>
  TD3DrawVert = packed record
    Xyz: array[0..2] of Single;
    St: array[0..1] of Single;
    Normal: array[0..2] of Single;
    Tangents: array[0..1, 0..2] of Single;
    Color: array[0..3] of Byte;
  end;
  PD3DrawVert = ^TD3DrawVert;

  /// <summary>viewEntity_t: the space of the surfaces of an entity in the view</summary>
  TD3BackendSpace = record
    /// <summary>modelMatrix: local to world</summary>
    ModelMatrix: TD3Matrix4;
    /// <summary>modelViewMatrix: local to eye, the matrix loaded for the surfaces</summary>
    ModelViewMatrix: TD3Matrix4;
    /// <summary>weaponDepthHack: the depth range is halved and the projection pulled closer</summary>
    WeaponDepthHack: Boolean;
    /// <summary>modelDepthHack: subtracted from the projection (0: none)</summary>
    ModelDepthHack: Single;
    /// <summary>entityDef is not NULL (2026-12-20, slice 6: an xray subview draws only the entities of index 2)
    /// </summary>
    HasEntityDef: Boolean;
    /// <summary>entityDef->parms.xrayIndex</summary>
    XrayIndex: Integer;
  end;

  /// <summary>srfTriangles_t as the backend draws it: the vertex cache of its vertices and its indexes</summary>
  TD3BackendTriangles = record
    /// <summary>numVerts</summary>
    NumVerts: Integer;
    /// <summary>ambientCache: a handle of the vertex cache, D3_NO_VERTEX_CACHE if none</summary>
    AmbientCache: Integer;
    /// <summary>indexes (numIndexes is its length; no index buffer: r_useIndexBuffers 0)</summary>
    Indexes: TArray<Integer>;
  end;

  /// <summary>drawSurf_t</summary>
  TD3BackendSurface = record
    /// <summary>space: the index in TD3BackendView.Spaces</summary>
    Space: Integer;
    /// <summary>material</summary>
    Material: ID3BackendMaterial;
    /// <summary>shaderRegisters: the registers of the material evaluated for the surface</summary>
    ShaderRegisters: TArray<Single>;
    /// <summary>scissorRect</summary>
    ScissorRect: TD3ScreenRect;
    /// <summary>geo</summary>
    Geometry: TD3BackendTriangles;
    /// <summary>
    ///   dynamicTexCoords (2026-12-20, slice 6): a handle of the vertex cache with numVerts packed idVec3 (the
    ///   coordinates of a TG_SKYBOX_CUBE or TG_WOBBLESKY_CUBE stage, R_SkyboxTexGen), D3_NO_VERTEX_CACHE if none
    /// </summary>
    DynamicTexCoords: Integer;
  end;

  /// <summary>The members of viewLight_t that RB_DetermineLightScale reads</summary>
  TD3BackendLight = record
    /// <summary>lightShader</summary>
    Material: ID3BackendMaterial;
    /// <summary>shaderRegisters of the light</summary>
    ShaderRegisters: TArray<Single>;
    /// <summary>localInteractions, globalInteractions or translucentInteractions is not empty</summary>
    HasInteractions: Boolean;
    /// <summary>What the light loop and the stencil shadows read (slice 3)</summary>
    Shadows: TD3BackendLightShadows;
    /// <summary>
    ///   localInteractions (2026-12-19, the scene adapter): the lit surfaces of materials with MF_NOSELFSHADOW, in the
    ///   order they are drawn; the geometry is the light triangles on the vertex cache of the ambient surface
    /// </summary>
    LocalInteractions: TArray<TD3BackendSurface>;
    /// <summary>globalInteractions: the other lit opaque and perforated surfaces</summary>
    GlobalInteractions: TArray<TD3BackendSurface>;
    /// <summary>translucentInteractions</summary>
    TranslucentInteractions: TArray<TD3BackendSurface>;
    /// <summary>The members of the view light and of its definition that the light passes read</summary>
    Parms: TD3BackendLightParms;
    /// <summary>falloffImage (2026-12-20, slice 6: the blend lights); nil if the image manager has none</summary>
    FalloffImage: ID3BackendImage;
  end;

  /// <summary>viewDef_t as the backend reads it, with the passes of TD3DrawViewPlan</summary>
  TD3BackendView = record
    /// <summary>viewEntitys is not NULL: a 3D view (otherwise a 2D one: no depth, no stencil)</summary>
    HasViewEntities: Boolean;
    /// <summary>isMirror: the faces are culled the other way</summary>
    IsMirror: Boolean;
    /// <summary>viewport, in the window</summary>
    Viewport: TD3ScreenRect;
    /// <summary>scissor, in the viewport</summary>
    Scissor: TD3ScreenRect;
    /// <summary>projectionMatrix</summary>
    ProjectionMatrix: TD3Matrix4;
    /// <summary>numClipPlanes: 0 or 1 (a subview behind a mirror)</summary>
    NumClipPlanes: Integer;
    /// <summary>clipPlanes[0], in the world</summary>
    ClipPlane: TGeoPlane;
    /// <summary>The spaces of the surfaces (the viewEntitys)</summary>
    Spaces: TArray<TD3BackendSpace>;
    /// <summary>drawSurfs, sorted</summary>
    DrawSurfs: TArray<TD3BackendSurface>;
    /// <summary>viewLights, in the order of the view</summary>
    Lights: TArray<TD3BackendLight>;
    /// <summary>
    ///   The passes of the view (TD3DrawViewPlan.Plan); the SubviewView passes are commands of their own
    /// </summary>
    Passes: TArray<TD3DrawPass>;
    /// <summary>isXraySubview (2026-12-20, slice 6)</summary>
    IsXraySubview: Boolean;
    /// <summary>renderView.vieworg: the eye in the world (the program environment, the fog)</summary>
    ViewOrigin: TIdVec3;
    /// <summary>The world space (worldSpace) is in Spaces at WorldSpace: a fog light draws its frustum in it</summary>
    HasWorldSpace: Boolean;
    /// <summary>The index of the world space in Spaces, when HasWorldSpace</summary>
    WorldSpace: Integer;
    /// <summary>floatTime (2026-12-20, slice 8): renderView.time * 0.001, the clock of the cinematics</summary>
    FloatTime: Single;
    /// <summary>renderView.shaderParms[11]: the time offset of the cinematics, in seconds</summary>
    CinematicTimeOffset: Single;
  end;

  /// <summary>renderCommand_t</summary>
  TD3BackendCommandKind = (Nop, DrawView, SetBuffer, CopyRender, SwapBuffers);

  /// <summary>A render command: emptyCommand_t and the members of the commands of its kind</summary>
  TD3BackendCommand = record
    /// <summary>commandId</summary>
    Kind: TD3BackendCommandKind;
    /// <summary>drawSurfsCommand_t.viewDef</summary>
    View: TD3BackendView;
    /// <summary>setBufferCommand_t.buffer (GL_BACK...)</summary>
    Buffer: Cardinal;
    /// <summary>setBufferCommand_t.frameCount</summary>
    FrameCount: Integer;
    /// <summary>copyRenderCommand_t.x, y (2026-12-20, slice 8): the corner of the crop in the back buffer</summary>
    CopyX, CopyY: Integer;
    /// <summary>copyRenderCommand_t.imageWidth, imageHeight: the size of the crop</summary>
    CopyWidth, CopyHeight: Integer;
    /// <summary>
    ///   copyRenderCommand_t.image: the image the crop is copied into (an ID3BackendCopyImage); nil copies nothing
    /// </summary>
    CopyImage: ID3BackendImage;
    /// <summary>A command of the kind, without a view</summary>
    class function Make(const AKind: TD3BackendCommandKind): TD3BackendCommand; static;
    /// <summary>RC_DRAW_VIEW of the view</summary>
    class function MakeDrawView(const AView: TD3BackendView): TD3BackendCommand; static;
    /// <summary>RC_SET_BUFFER</summary>
    class function MakeSetBuffer(const ABuffer: Cardinal; const AFrameCount: Integer): TD3BackendCommand; static;
    /// <summary>RC_COPY_RENDER of a crop into an image (slice 8)</summary>
    class function MakeCopyRender(const AX, AY, AWidth, AHeight: Integer;
      const AImage: ID3BackendImage): TD3BackendCommand; static;
  end;

implementation

{ TD3BackendCommand }

class function TD3BackendCommand.Make(const AKind: TD3BackendCommandKind): TD3BackendCommand;
begin
  Result := Default(TD3BackendCommand);
  Result.Kind := AKind;
end;

class function TD3BackendCommand.MakeDrawView(const AView: TD3BackendView): TD3BackendCommand;
begin
  Result := Make(TD3BackendCommandKind.DrawView);
  Result.View := AView;
end;

class function TD3BackendCommand.MakeSetBuffer(const ABuffer: Cardinal;
  const AFrameCount: Integer): TD3BackendCommand;
begin
  Result := Make(TD3BackendCommandKind.SetBuffer);
  Result.Buffer := ABuffer;
  Result.FrameCount := AFrameCount;
end;

class function TD3BackendCommand.MakeCopyRender(const AX, AY, AWidth, AHeight: Integer;
  const AImage: ID3BackendImage): TD3BackendCommand;
begin
  Result := Make(TD3BackendCommandKind.CopyRender);
  Result.CopyX := AX;
  Result.CopyY := AY;
  Result.CopyWidth := AWidth;
  Result.CopyHeight := AHeight;
  Result.CopyImage := AImage;
end;

end.
