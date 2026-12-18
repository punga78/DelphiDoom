{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - a material with fixed flags               }
{                                                                              }
{  A material whose flags are given and whose light stages always (or never)   }
{  add light: the materials of a world without declarations and of the tests.  }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.FixedMaterial;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types, DelphiDoom.D3Render.Material.Intf;

type
  /// <summary>A material with the flags given; <c>AddsLight</c> gives the same answer at every time</summary>
  TD3FixedMaterial = class(TInterfacedObject, ID3RenderMaterial)
  strict private
    FInfo: TD3MaterialInfo;
    FAddsLight: Boolean;
  public
    /// <summary>A material with these flags; <c>AAddsLight</c> is the answer of AddsLight</summary>
    constructor Create(const AInfo: TD3MaterialInfo; const AAddsLight: Boolean = True);
    /// <summary>
    ///   The flags of a plain opaque material with that name: drawn, lit, casting shadows (also as a light), sort
    ///   SS_OPAQUE, spectrum 0
    /// </summary>
    class function OpaqueInfo(const AName: AnsiString): TD3MaterialInfo; static;
    /// <summary>The flags</summary>
    function Info: TD3MaterialInfo;
    /// <summary>The answer given to the constructor</summary>
    function AddsLight(const AShaderParms: TD3ShaderParms; const ATime: Single): Boolean;
  end;

implementation

{ TD3FixedMaterial }

constructor TD3FixedMaterial.Create(const AInfo: TD3MaterialInfo; const AAddsLight: Boolean);
begin
  inherited Create;
  FInfo := AInfo;
  FAddsLight := AAddsLight;
end;

class function TD3FixedMaterial.OpaqueInfo(const AName: AnsiString): TD3MaterialInfo;
begin
  Result := Default(TD3MaterialInfo);
  Result.Name := AName;
  Result.Sort := D3_SS_OPAQUE;
  Result.Coverage := TD3MaterialCoverage.Opaque;
  Result.IsDrawn := True;
  Result.ReceivesLighting := True;
  Result.SurfaceCastsShadow := True;
  Result.LightCastsShadows := True;
  Result.AllowOverlays := True;
end;

function TD3FixedMaterial.Info: TD3MaterialInfo;
begin
  Result := FInfo;
end;

function TD3FixedMaterial.AddsLight(const AShaderParms: TD3ShaderParms; const ATime: Single): Boolean;
begin
  Result := FAddsLight;
end;

end.
