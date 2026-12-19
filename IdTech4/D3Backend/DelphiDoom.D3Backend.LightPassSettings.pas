{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the cvars of the light loop and the shadows    }
{                                                                              }
{  ID3LightPassSettings with the defaults of RenderSystem_init.cpp, changed    }
{  by the console or by the tests. Written for the repository.                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.LightPassSettings;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.LightPassSettings.Intf;

type
  /// <summary>
  ///   The cvars of the light loop as fields, starting at the defaults of the original: r_shadows 1,
  ///   r_useExternalShadows 1, r_showShadows 0, r_shadowPolygonFactor 0, r_shadowPolygonOffset -1,
  ///   r_useDepthBoundsTest 1, r_useShadowVertexProgram 1, r_useTwoSidedStencil 1, r_skipTranslucent 0
  /// </summary>
  TD3LightPassSettings = class(TInterfacedObject, ID3LightPassSettings)
  strict private
    FShadows: Boolean;
    FUseExternalShadows: Integer;
    FShowShadows: Integer;
    FShadowPolygonFactor: Single;
    FShadowPolygonOffset: Single;
    FUseDepthBoundsTest: Boolean;
    FUseShadowVertexProgram: Boolean;
    FUseTwoSidedStencil: Boolean;
    FSkipTranslucent: Boolean;
  public
    /// <summary>The defaults of RenderSystem_init.cpp</summary>
    constructor Create;
    /// <summary>r_shadows</summary>
    function Shadows: Boolean;
    /// <summary>r_useExternalShadows</summary>
    function UseExternalShadows: Integer;
    /// <summary>r_showShadows</summary>
    function ShowShadows: Integer;
    /// <summary>r_shadowPolygonFactor</summary>
    function ShadowPolygonFactor: Single;
    /// <summary>r_shadowPolygonOffset</summary>
    function ShadowPolygonOffset: Single;
    /// <summary>r_useDepthBoundsTest</summary>
    function UseDepthBoundsTest: Boolean;
    /// <summary>r_useShadowVertexProgram</summary>
    function UseShadowVertexProgram: Boolean;
    /// <summary>r_useTwoSidedStencil</summary>
    function UseTwoSidedStencil: Boolean;
    /// <summary>r_skipTranslucent</summary>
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

{ TD3LightPassSettings }

constructor TD3LightPassSettings.Create;
begin
  inherited Create;
  FShadows := True;
  FUseExternalShadows := 1;
  FShowShadows := 0;
  FShadowPolygonFactor := 0;
  FShadowPolygonOffset := -1;
  FUseDepthBoundsTest := True;
  FUseShadowVertexProgram := True;
  FUseTwoSidedStencil := True;
  FSkipTranslucent := False;
end;

function TD3LightPassSettings.Shadows: Boolean;
begin
  Result := FShadows;
end;

function TD3LightPassSettings.UseExternalShadows: Integer;
begin
  Result := FUseExternalShadows;
end;

function TD3LightPassSettings.ShowShadows: Integer;
begin
  Result := FShowShadows;
end;

function TD3LightPassSettings.ShadowPolygonFactor: Single;
begin
  Result := FShadowPolygonFactor;
end;

function TD3LightPassSettings.ShadowPolygonOffset: Single;
begin
  Result := FShadowPolygonOffset;
end;

function TD3LightPassSettings.UseDepthBoundsTest: Boolean;
begin
  Result := FUseDepthBoundsTest;
end;

function TD3LightPassSettings.UseShadowVertexProgram: Boolean;
begin
  Result := FUseShadowVertexProgram;
end;

function TD3LightPassSettings.UseTwoSidedStencil: Boolean;
begin
  Result := FUseTwoSidedStencil;
end;

function TD3LightPassSettings.SkipTranslucent: Boolean;
begin
  Result := FSkipTranslucent;
end;

procedure TD3LightPassSettings.SetShadows(const AValue: Boolean);
begin
  FShadows := AValue;
end;

procedure TD3LightPassSettings.SetUseExternalShadows(const AValue: Integer);
begin
  FUseExternalShadows := AValue;
end;

procedure TD3LightPassSettings.SetShowShadows(const AValue: Integer);
begin
  FShowShadows := AValue;
end;

procedure TD3LightPassSettings.SetShadowPolygonFactor(const AValue: Single);
begin
  FShadowPolygonFactor := AValue;
end;

procedure TD3LightPassSettings.SetShadowPolygonOffset(const AValue: Single);
begin
  FShadowPolygonOffset := AValue;
end;

procedure TD3LightPassSettings.SetUseDepthBoundsTest(const AValue: Boolean);
begin
  FUseDepthBoundsTest := AValue;
end;

procedure TD3LightPassSettings.SetUseShadowVertexProgram(const AValue: Boolean);
begin
  FUseShadowVertexProgram := AValue;
end;

procedure TD3LightPassSettings.SetUseTwoSidedStencil(const AValue: Boolean);
begin
  FUseTwoSidedStencil := AValue;
end;

procedure TD3LightPassSettings.SetSkipTranslucent(const AValue: Boolean);
begin
  FSkipTranslucent := AValue;
end;

end.
