{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the passes of a view after the depth (contract)}
{                                                                              }
{  The passes that RB_STD_DrawView calls after the depth fill: the             }
{  interactions, the light scale, the shader passes, the fog and blend lights. }
{  They are slices 3 to 7 of docs\DOOM3_BACKEND_ARB2.md; the backend calls     }
{  them in the order of the original. Written for the repository.             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.ViewPasses.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Render.DrawPass.Types,
  DelphiDoom.D3Backend.View.Types;

type
  /// <summary>
  ///   The passes of RB_STD_DrawView after the depth fill. Every method is called even when its passes are empty, as
  ///   the original calls its function: AViewPasses are the passes of TD3DrawViewPlan that it draws
  /// </summary>
  ID3BackendViewPasses = interface
    ['{C7A2E915-3F68-4D0B-B51E-89D4A6C3027F}']
    /// <summary>
    ///   RB_ARB2_DrawInteractions: ALightPasses are the BeginLight, StencilShadows, Interactions and
    ///   TranslucentInteractions passes of the view, in order
    /// </summary>
    procedure DrawInteractions(const AView: TD3BackendView; const ALightPasses: TArray<TD3DrawPass>);
    /// <summary>RB_STD_LightScale with the scales of RB_DetermineLightScale</summary>
    procedure LightScale(const AView: TD3BackendView; const ALightScale, AOverBright: Single);
    /// <summary>
    ///   RB_STD_DrawShaderPasses of ACount surfaces of the view from AFirst: the number of surfaces it processed
    ///   (2026-12-20, slice 6: the backend calls it with every surface, then with the rest if the number is less)
    /// </summary>
    function DrawShaderPasses(const AView: TD3BackendView; const AFirst, ACount: Integer): Integer;
    /// <summary>RB_STD_FogAllLights: AFogPasses are the FogLight and BlendLight passes of the view, in order</summary>
    procedure FogAllLights(const AView: TD3BackendView; const AFogPasses: TArray<TD3DrawPass>);
  end;

implementation

end.
