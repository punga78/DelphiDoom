{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the passes of a view after the depth           }
{                                                                              }
{  ID3BackendViewPasses on the classes of the passes: the light loop (given),  }
{  the light scale, the shader passes and the fog and blend lights. Written    }
{  for the repository.                                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later, as the   }
{  units derived from the Doom 3 GPL source code that it puts together         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.ViewPasses;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Render.DrawPass.Types,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.ViewPasses.Intf,
  DelphiDoom.D3Backend.ShaderPass,
  DelphiDoom.D3Backend.FogLightPass,
  DelphiDoom.D3Backend.LightScalePass;

type
  /// <summary>
  ///   The light loop of a view (RB_ARB2_DrawInteractions: TD3LightInteractionPass.Draw, or a fake in the tests)
  /// </summary>
  TD3BackendInteractionsProcedure = reference to procedure(const AView: TD3BackendView;
    const ALightPasses: TArray<TD3DrawPass>);

  /// <summary>
  ///   The passes of RB_STD_DrawView after the depth fill on their classes. The passes are not owned (the factory
  ///   owns them); the views come from the state of the view that the passes share, AView is the same view
  /// </summary>
  TD3BackendViewPasses = class(TInterfacedObject, ID3BackendViewPasses)
  strict private
    FInteractions: TD3BackendInteractionsProcedure;
    FLightScale: TD3LightScalePass;
    FShaderPass: TD3ShaderPass;
    FFogPass: TD3FogLightPass;
  public
    /// <summary>EArgumentNilException if a pass is nil</summary>
    constructor Create(const AInteractions: TD3BackendInteractionsProcedure; const ALightScale: TD3LightScalePass;
      const AShaderPass: TD3ShaderPass; const AFogPass: TD3FogLightPass);
    /// <summary>RB_ARB2_DrawInteractions</summary>
    procedure DrawInteractions(const AView: TD3BackendView; const ALightPasses: TArray<TD3DrawPass>);
    /// <summary>RB_STD_LightScale (the scales are those of the state of the view)</summary>
    procedure LightScale(const AView: TD3BackendView; const ALightScale, AOverBright: Single);
    /// <summary>RB_STD_DrawShaderPasses</summary>
    function DrawShaderPasses(const AView: TD3BackendView; const AFirst, ACount: Integer): Integer;
    /// <summary>RB_STD_FogAllLights: every light of the view, as the original (the plan is not read)</summary>
    procedure FogAllLights(const AView: TD3BackendView; const AFogPasses: TArray<TD3DrawPass>);
  end;

implementation

uses
  System.SysUtils;

resourcestring
  SViewPassesInteractionsNil = 'The passes of a view need the light loop';
  SViewPassesLightScaleNil = 'The passes of a view need the light scale';
  SViewPassesShaderNil = 'The passes of a view need the shader passes';
  SViewPassesFogNil = 'The passes of a view need the fog lights';

{ TD3BackendViewPasses }

constructor TD3BackendViewPasses.Create(const AInteractions: TD3BackendInteractionsProcedure;
  const ALightScale: TD3LightScalePass; const AShaderPass: TD3ShaderPass; const AFogPass: TD3FogLightPass);
begin
  inherited Create;
  if not Assigned(AInteractions) then
    raise EArgumentNilException.Create(SViewPassesInteractionsNil);
  if not Assigned(ALightScale) then
    raise EArgumentNilException.Create(SViewPassesLightScaleNil);
  if not Assigned(AShaderPass) then
    raise EArgumentNilException.Create(SViewPassesShaderNil);
  if not Assigned(AFogPass) then
    raise EArgumentNilException.Create(SViewPassesFogNil);
  FInteractions := AInteractions;
  FLightScale := ALightScale;
  FShaderPass := AShaderPass;
  FFogPass := AFogPass;
end;

procedure TD3BackendViewPasses.DrawInteractions(const AView: TD3BackendView;
  const ALightPasses: TArray<TD3DrawPass>);
begin
  FInteractions(AView, ALightPasses);
end;

procedure TD3BackendViewPasses.LightScale(const AView: TD3BackendView; const ALightScale, AOverBright: Single);
begin
  FLightScale.Draw;
end;

function TD3BackendViewPasses.DrawShaderPasses(const AView: TD3BackendView; const AFirst, ACount: Integer): Integer;
begin
  Result := FShaderPass.Draw(AFirst, ACount);
end;

procedure TD3BackendViewPasses.FogAllLights(const AView: TD3BackendView; const AFogPasses: TArray<TD3DrawPass>);
begin
  FFogPass.Draw;
end;

end.
