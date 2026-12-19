{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the passes after the depth        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.FakeViewPasses;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Classes,
  DelphiDoom.D3Render.DrawPass.Types,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.ViewPasses.Intf;

type
  /// <summary>
  ///   ID3BackendViewPasses for the tests: every call writes the PASS line that the stubs of the harness write for the
  ///   same function, and keeps the passes it received
  /// </summary>
  TTestD3BackendViewPasses = class(TInterfacedObject, ID3BackendViewPasses)
  strict private
    FLines: TStrings;
    FLightPasses: TArray<TD3DrawPass>;
    FFogPasses: TArray<TD3DrawPass>;
    FCalls: Integer;
  public
    /// <summary>The lines are not owned</summary>
    constructor Create(const ALines: TStrings);
    /// <summary>PASS RB_ARB2_DrawInteractions</summary>
    procedure DrawInteractions(const AView: TD3BackendView; const ALightPasses: TArray<TD3DrawPass>);
    /// <summary>PASS RB_STD_LightScale with the bits of the two scales</summary>
    procedure LightScale(const AView: TD3BackendView; const ALightScale, AOverBright: Single);
    /// <summary>PASS RB_STD_DrawShaderPasses with the first surface and the number drawn</summary>
    procedure DrawShaderPasses(const AView: TD3BackendView; const APass: TD3DrawPass);
    /// <summary>PASS RB_STD_FogAllLights</summary>
    procedure FogAllLights(const AView: TD3BackendView; const AFogPasses: TArray<TD3DrawPass>);
    /// <summary>The light passes of the last DrawInteractions</summary>
    property LightPasses: TArray<TD3DrawPass> read FLightPasses;
    /// <summary>The passes of the last FogAllLights</summary>
    property FogPasses: TArray<TD3DrawPass> read FFogPasses;
    /// <summary>The calls received</summary>
    property Calls: Integer read FCalls;
  end;

implementation

uses
  System.SysUtils;

{ TTestD3BackendViewPasses }

constructor TTestD3BackendViewPasses.Create(const ALines: TStrings);
begin
  inherited Create;
  FLines := ALines;
end;

procedure TTestD3BackendViewPasses.DrawInteractions(const AView: TD3BackendView;
  const ALightPasses: TArray<TD3DrawPass>);
begin
  Inc(FCalls);
  FLightPasses := ALightPasses;
  FLines.Add('PASS RB_ARB2_DrawInteractions');
end;

procedure TTestD3BackendViewPasses.LightScale(const AView: TD3BackendView; const ALightScale, AOverBright: Single);
var
  LLightScale, LOverBright: Single;
begin
  Inc(FCalls);
  LLightScale := ALightScale;
  LOverBright := AOverBright;
  FLines.Add(Format('PASS RB_STD_LightScale lightScale=#%.8X overBright=#%.8X', [PCardinal(@LLightScale)^,
    PCardinal(@LOverBright)^]));
end;

procedure TTestD3BackendViewPasses.DrawShaderPasses(const AView: TD3BackendView; const APass: TD3DrawPass);
begin
  Inc(FCalls);
  FLines.Add(Format('PASS RB_STD_DrawShaderPasses first=%d drawn=%d', [APass.FirstSurface, APass.NumSurfaces]));
end;

procedure TTestD3BackendViewPasses.FogAllLights(const AView: TD3BackendView; const AFogPasses: TArray<TD3DrawPass>);
begin
  Inc(FCalls);
  FFogPasses := AFogPasses;
  FLines.Add('PASS RB_STD_FogAllLights');
end;

end.
