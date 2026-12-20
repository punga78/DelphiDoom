{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the cvars of the shader passes and the fog     }
{                                                                              }
{  ID3ShaderPassSettings with the defaults of RenderSystem_init.cpp, changed   }
{  by the console or by the tests. Written for the repository.                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.ShaderPassSettings;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.ShaderPassSettings.Intf;

type
  /// <summary>
  ///   The cvars of the shader passes as fields, starting at the defaults of the original: r_skipAmbient,
  ///   r_skipPostProcess, r_skipNewAmbient, r_skipFogLights, r_skipBlendLights and r_skipLightScale all 0
  /// </summary>
  TD3ShaderPassSettings = class(TInterfacedObject, ID3ShaderPassSettings)
  strict private
    FSkipAmbient: Boolean;
    FSkipPostProcess: Boolean;
    FSkipNewAmbient: Boolean;
    FSkipFogLights: Boolean;
    FSkipBlendLights: Boolean;
    FSkipLightScale: Boolean;
  public
    /// <summary>r_skipAmbient</summary>
    function SkipAmbient: Boolean;
    /// <summary>r_skipPostProcess</summary>
    function SkipPostProcess: Boolean;
    /// <summary>r_skipNewAmbient</summary>
    function SkipNewAmbient: Boolean;
    /// <summary>r_skipFogLights</summary>
    function SkipFogLights: Boolean;
    /// <summary>r_skipBlendLights</summary>
    function SkipBlendLights: Boolean;
    /// <summary>r_skipLightScale</summary>
    function SkipLightScale: Boolean;
    /// <summary>Sets r_skipAmbient</summary>
    procedure SetSkipAmbient(const AValue: Boolean);
    /// <summary>Sets r_skipPostProcess</summary>
    procedure SetSkipPostProcess(const AValue: Boolean);
    /// <summary>Sets r_skipNewAmbient</summary>
    procedure SetSkipNewAmbient(const AValue: Boolean);
    /// <summary>Sets r_skipFogLights</summary>
    procedure SetSkipFogLights(const AValue: Boolean);
    /// <summary>Sets r_skipBlendLights</summary>
    procedure SetSkipBlendLights(const AValue: Boolean);
    /// <summary>Sets r_skipLightScale</summary>
    procedure SetSkipLightScale(const AValue: Boolean);
  end;

implementation

{ TD3ShaderPassSettings }

function TD3ShaderPassSettings.SkipAmbient: Boolean;
begin
  Result := FSkipAmbient;
end;

function TD3ShaderPassSettings.SkipPostProcess: Boolean;
begin
  Result := FSkipPostProcess;
end;

function TD3ShaderPassSettings.SkipNewAmbient: Boolean;
begin
  Result := FSkipNewAmbient;
end;

function TD3ShaderPassSettings.SkipFogLights: Boolean;
begin
  Result := FSkipFogLights;
end;

function TD3ShaderPassSettings.SkipBlendLights: Boolean;
begin
  Result := FSkipBlendLights;
end;

function TD3ShaderPassSettings.SkipLightScale: Boolean;
begin
  Result := FSkipLightScale;
end;

procedure TD3ShaderPassSettings.SetSkipAmbient(const AValue: Boolean);
begin
  FSkipAmbient := AValue;
end;

procedure TD3ShaderPassSettings.SetSkipPostProcess(const AValue: Boolean);
begin
  FSkipPostProcess := AValue;
end;

procedure TD3ShaderPassSettings.SetSkipNewAmbient(const AValue: Boolean);
begin
  FSkipNewAmbient := AValue;
end;

procedure TD3ShaderPassSettings.SetSkipFogLights(const AValue: Boolean);
begin
  FSkipFogLights := AValue;
end;

procedure TD3ShaderPassSettings.SetSkipBlendLights(const AValue: Boolean);
begin
  FSkipBlendLights := AValue;
end;

procedure TD3ShaderPassSettings.SetSkipLightScale(const AValue: Boolean);
begin
  FSkipLightScale := AValue;
end;

end.
