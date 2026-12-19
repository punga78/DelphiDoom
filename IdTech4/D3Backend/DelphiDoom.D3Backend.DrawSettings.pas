{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the cvars of the drawing                       }
{                                                                              }
{  ID3BackendDrawSettings with the defaults of RenderSystem_init.cpp, changed  }
{  by the console or by the tests. Written for the repository.                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.DrawSettings;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.DrawSettings.Intf;

type
  /// <summary>
  ///   The cvars of the drawing as fields, starting at the defaults of the original: r_offsetfactor 0, r_offsetunits
  ///   -600, r_lightScale 2, r_singleTriangle 0, r_skipRender 0, r_clear "2", r_finish 0, r_frontBuffer 0
  /// </summary>
  TD3BackendDrawSettings = class(TInterfacedObject, ID3BackendDrawSettings)
  strict private
    FOffsetFactor: Single;
    FOffsetUnits: Single;
    FLightScale: Single;
    FSingleTriangle: Boolean;
    FSkipRender: Boolean;
    FClearMode: string;
    FFinish: Boolean;
    FFrontBuffer: Boolean;
  public
    /// <summary>The defaults of RenderSystem_init.cpp</summary>
    constructor Create;
    /// <summary>r_offsetfactor</summary>
    function OffsetFactor: Single;
    /// <summary>r_offsetunits</summary>
    function OffsetUnits: Single;
    /// <summary>r_lightScale</summary>
    function LightScale: Single;
    /// <summary>r_singleTriangle</summary>
    function SingleTriangle: Boolean;
    /// <summary>r_skipRender</summary>
    function SkipRender: Boolean;
    /// <summary>r_clear</summary>
    function ClearMode: string;
    /// <summary>r_finish</summary>
    function Finish: Boolean;
    /// <summary>r_frontBuffer</summary>
    function FrontBuffer: Boolean;
    /// <summary>Sets r_offsetfactor</summary>
    procedure SetOffsetFactor(const AValue: Single);
    /// <summary>Sets r_offsetunits</summary>
    procedure SetOffsetUnits(const AValue: Single);
    /// <summary>Sets r_lightScale</summary>
    procedure SetLightScale(const AValue: Single);
    /// <summary>Sets r_singleTriangle</summary>
    procedure SetSingleTriangle(const AValue: Boolean);
    /// <summary>Sets r_skipRender</summary>
    procedure SetSkipRender(const AValue: Boolean);
    /// <summary>Sets r_clear</summary>
    procedure SetClearMode(const AValue: string);
    /// <summary>Sets r_finish</summary>
    procedure SetFinish(const AValue: Boolean);
    /// <summary>Sets r_frontBuffer</summary>
    procedure SetFrontBuffer(const AValue: Boolean);
  end;

implementation

{ TD3BackendDrawSettings }

constructor TD3BackendDrawSettings.Create;
begin
  inherited Create;
  FOffsetFactor := 0;
  FOffsetUnits := -600;
  FLightScale := 2;
  FSingleTriangle := False;
  FSkipRender := False;
  FClearMode := '2';
  FFinish := False;
  FFrontBuffer := False;
end;

function TD3BackendDrawSettings.OffsetFactor: Single;
begin
  Result := FOffsetFactor;
end;

function TD3BackendDrawSettings.OffsetUnits: Single;
begin
  Result := FOffsetUnits;
end;

function TD3BackendDrawSettings.LightScale: Single;
begin
  Result := FLightScale;
end;

function TD3BackendDrawSettings.SingleTriangle: Boolean;
begin
  Result := FSingleTriangle;
end;

function TD3BackendDrawSettings.SkipRender: Boolean;
begin
  Result := FSkipRender;
end;

function TD3BackendDrawSettings.ClearMode: string;
begin
  Result := FClearMode;
end;

function TD3BackendDrawSettings.Finish: Boolean;
begin
  Result := FFinish;
end;

function TD3BackendDrawSettings.FrontBuffer: Boolean;
begin
  Result := FFrontBuffer;
end;

procedure TD3BackendDrawSettings.SetOffsetFactor(const AValue: Single);
begin
  FOffsetFactor := AValue;
end;

procedure TD3BackendDrawSettings.SetOffsetUnits(const AValue: Single);
begin
  FOffsetUnits := AValue;
end;

procedure TD3BackendDrawSettings.SetLightScale(const AValue: Single);
begin
  FLightScale := AValue;
end;

procedure TD3BackendDrawSettings.SetSingleTriangle(const AValue: Boolean);
begin
  FSingleTriangle := AValue;
end;

procedure TD3BackendDrawSettings.SetSkipRender(const AValue: Boolean);
begin
  FSkipRender := AValue;
end;

procedure TD3BackendDrawSettings.SetClearMode(const AValue: string);
begin
  FClearMode := AValue;
end;

procedure TD3BackendDrawSettings.SetFinish(const AValue: Boolean);
begin
  FFinish := AValue;
end;

procedure TD3BackendDrawSettings.SetFrontBuffer(const AValue: Boolean);
begin
  FFrontBuffer := AValue;
end;

end.
