{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the cvars of the light loop and the shadows    }
{                                                                              }
{  The cvars that RB_ARB2_DrawInteractions, RB_StencilShadowPass and           }
{  RB_T_Shadow read (slice 3 of docs\DOOM3_BACKEND_ARB2.md). Written for the   }
{  repository.                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.LightPassSettings.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

type
  /// <summary>
  ///   The cvars of the light loop and of the stencil shadows, read at every call as the idCVar of the original
  /// </summary>
  ID3LightPassSettings = interface
    ['{0E7C4A92-D15B-4B38-86F3-2A9E5C71D04B}']
    /// <summary>r_shadows (default true): the stencil shadows are drawn</summary>
    function Shadows: Boolean;
    /// <summary>
    ///   r_useExternalShadows (default 1): 1 skips the caps when the view is outside the shadow projection or outside
    ///   the light, 2 forces no caps, 0 draws every index
    /// </summary>
    function UseExternalShadows: Integer;
    /// <summary>r_showShadows (default 0): 1 the volumes as lines, 2 filled in, 3 the external ones in green</summary>
    function ShowShadows: Integer;
    /// <summary>r_shadowPolygonFactor (default 0): the factor of glPolygonOffset of the volumes</summary>
    function ShadowPolygonFactor: Single;
    /// <summary>r_shadowPolygonOffset (default -1): the bias of glPolygonOffset of the volumes, negated</summary>
    function ShadowPolygonOffset: Single;
    /// <summary>
    ///   r_useDepthBoundsTest (default true): the volumes are clipped to the depth range of their scissor
    /// </summary>
    function UseDepthBoundsTest: Boolean;
    /// <summary>
    ///   r_useShadowVertexProgram (default true): the vertex program projects the turbo shadows (it is bound for
    ///   every light and gets the light origin of every space)
    /// </summary>
    function UseShadowVertexProgram: Boolean;
    /// <summary>
    ///   r_useTwoSidedStencil (default true): only printed when the context is made; the stencil shadows of the GPL
    ///   source never read it (no glActiveStencilFaceEXT in RB_T_Shadow)
    /// </summary>
    function UseTwoSidedStencil: Boolean;
    /// <summary>r_skipTranslucent (default false): no translucent interactions</summary>
    function SkipTranslucent: Boolean;
    /// <summary>Sets r_shadows</summary>
    procedure SetShadows(const AValue: Boolean);
    /// <summary>Sets r_useExternalShadows</summary>
    procedure SetUseExternalShadows(const AValue: Integer);
    /// <summary>Sets r_showShadows</summary>
    procedure SetShowShadows(const AValue: Integer);
    /// <summary>Sets r_shadowPolygonFactor</summary>
    procedure SetShadowPolygonFactor(const AValue: Single);
    /// <summary>Sets r_shadowPolygonOffset</summary>
    procedure SetShadowPolygonOffset(const AValue: Single);
    /// <summary>Sets r_useDepthBoundsTest</summary>
    procedure SetUseDepthBoundsTest(const AValue: Boolean);
    /// <summary>Sets r_useShadowVertexProgram</summary>
    procedure SetUseShadowVertexProgram(const AValue: Boolean);
    /// <summary>Sets r_useTwoSidedStencil</summary>
    procedure SetUseTwoSidedStencil(const AValue: Boolean);
    /// <summary>Sets r_skipTranslucent</summary>
    procedure SetSkipTranslucent(const AValue: Boolean);
  end;

implementation

end.
