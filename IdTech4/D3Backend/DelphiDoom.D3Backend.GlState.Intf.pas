{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the GL state machine (contract)                }
{                                                                              }
{  The calls of tr_backend.cpp that keep the GL state vector (glstate_t) of    }
{  the backend and send to OpenGL only what changed. Written for the           }
{  repository.                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.GlState.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Types;

type
  /// <summary>
  ///   The GL state of the backend (backEnd.glState and the GL_* functions of tr_backend.cpp). The passes set the state
  ///   only through it, so that a call that changes nothing makes no GL call
  /// </summary>
  ID3GlState = interface
    ['{E2A85C3F-71B6-4D09-9C4E-3F16B8D07A52}']
    /// <summary>
    ///   RB_SetDefaultGLState: every GL state that the backend touches, and the state vector cleared and forced
    /// </summary>
    procedure SetDefaultState;
    /// <summary>GL_SelectTexture: the active and the client texture unit; a unit out of range is a warning</summary>
    procedure SelectTexture(const AUnit: Integer);
    /// <summary>GL_Cull: the faces culled, swapped in a mirrored view</summary>
    procedure Cull(const ACullType: TMaterialCullType);
    /// <summary>
    ///   GL_TexEnv: the texture environment of the current unit; an invalid one raises ED3BackendException
    /// </summary>
    procedure TexEnv(const AEnvironment: Integer);
    /// <summary>GL_ClearStateDelta: the next State sets every item</summary>
    procedure ClearStateDelta;
    /// <summary>
    ///   GL_State: the depth function, the blend factors, the depth and the color masks, the polygon mode and the alpha
    ///   test of the GLS_* bits; invalid blend bits raise ED3BackendException
    /// </summary>
    procedure State(const AStateBits: Integer);
    /// <summary>RB_SetGL2D: the 640x480 view of the tools</summary>
    procedure SetGl2D;
    /// <summary>backEnd.viewDef->isMirror: the view being drawn is a mirror (Cull swaps the faces)</summary>
    procedure SetMirrorView(const AValue: Boolean);
    /// <summary>glState.currenttmu</summary>
    function CurrentTextureUnit: Integer;
    /// <summary>glState.faceCulling</summary>
    function FaceCulling: TMaterialCullType;
    /// <summary>glState.glStateBits: the bits of the last State that ran to its end</summary>
    function StateBits: Integer;
    /// <summary>glState.forceGlState: the next State ignores StateBits and sets everything</summary>
    function ForceState: Boolean;
    /// <summary>glState.tmu[AUnit].texEnv (0 after the reset); AUnit in 0..MAX_MULTITEXTURE_UNITS - 1</summary>
    function TextureEnvironment(const AUnit: Integer): Integer;
    // slice 2
    /// <summary>
    ///   glState.faceCulling = -1 (RB_BeginDrawingView): the next Cull sets the faces whatever the current type
    /// </summary>
    procedure InvalidateCull;
    /// <summary>
    ///   The GL part of idImage::Bind on the current unit: the texture kind enabled when it changes (only on the units
    ///   of the fixed pipeline), then glBindTexture if the texture is not the bound one of its kind
    /// </summary>
    procedure BindImage(const AType: TD3TextureType; const ATexture: Cardinal);
    /// <summary>idImageManager::BindNull: the texture kind of the current unit disabled</summary>
    procedure BindNullImage;
    /// <summary>
    ///   The end of RB_ExecuteBackEndCommands: glBindTexture(GL_TEXTURE_2D, 0) and the 2D texture of the unit 0
    ///   forgotten (the original writes tmu[0] whatever the current unit)
    /// </summary>
    procedure UnbindTexture2D;
    /// <summary>glState.tmu[AUnit].textureType</summary>
    function TextureType(const AUnit: Integer): TD3TextureType;
    // slice 4
    /// <summary>
    ///   The end of idImage::PurgeImage: current2DMap, current3DMap and currentCubeMap of every unit are -1, so the
    ///   next bind of any texture is a real one (no GL call)
    /// </summary>
    procedure ForgetTextureBindings;
    // slice 5 (2026-12-20)
    /// <summary>
    ///   GL_SelectTextureNoClient (draw_arb2.cpp): currenttmu = AUnit and glActiveTextureARB, always (no test of the
    ///   current unit or of the limits, the client unit stays)
    /// </summary>
    procedure SelectTextureNoClient(const AUnit: Integer);
    /// <summary>
    ///   glState.currenttmu = -1 (the end of RB_ARB2_CreateDrawInteractions): the next SelectTexture sets the unit
    ///   whatever it is
    /// </summary>
    procedure ForgetTextureUnit;
  end;

implementation

end.
