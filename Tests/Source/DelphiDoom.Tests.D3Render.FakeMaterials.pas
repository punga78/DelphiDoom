{******************************************************************************}
{                                                                              }
{  DelphiDoom: a fake of the materials of the D3Render frontend                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Render.FakeMaterials;

{$I DelphiDoom.D3Render.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.D3Render.Frontend.Types, DelphiDoom.D3Render.Material.Intf,
  DelphiDoom.D3Render.Materials.Intf;

type
  /// <summary>
  ///   Materials set by the tests: a name that was not set is a plain opaque material; the names asked for are
  ///   counted
  /// </summary>
  TD3FakeMaterials = class(TInterfacedObject, ID3RenderMaterials)
  strict private
    FMaterials: TDictionary<AnsiString, ID3RenderMaterial>;
    FAsked: TList<AnsiString>;
  public
    /// <summary>No material set</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Sets the flags of a material and whether, as a light, it adds light</summary>
    procedure SetMaterial(const AInfo: TD3MaterialInfo; const AAddsLight: Boolean = True);
    /// <summary>The flags of a plain opaque material with this sort and coverage</summary>
    class function Info(const AName: AnsiString; const ASort: Single;
      const ACoverage: TD3MaterialCoverage): TD3MaterialInfo; static;
    /// <summary>The material with that name</summary>
    function FindMaterial(const AName: AnsiString): ID3RenderMaterial;
    /// <summary>The names asked for, in order</summary>
    property Asked: TList<AnsiString> read FAsked;
  end;

implementation

uses
  DelphiDoom.D3Render.FixedMaterial;

{ TD3FakeMaterials }

constructor TD3FakeMaterials.Create;
begin
  inherited Create;
  FMaterials := TDictionary<AnsiString, ID3RenderMaterial>.Create;
  FAsked := TList<AnsiString>.Create;
end;

destructor TD3FakeMaterials.Destroy;
begin
  FAsked.Free;
  FMaterials.Free;
  inherited Destroy;
end;

procedure TD3FakeMaterials.SetMaterial(const AInfo: TD3MaterialInfo; const AAddsLight: Boolean);
begin
  FMaterials.AddOrSetValue(AInfo.Name, TD3FixedMaterial.Create(AInfo, AAddsLight));
end;

class function TD3FakeMaterials.Info(const AName: AnsiString; const ASort: Single;
  const ACoverage: TD3MaterialCoverage): TD3MaterialInfo;
begin
  Result := TD3FixedMaterial.OpaqueInfo(AName);
  Result.Sort := ASort;
  Result.Coverage := ACoverage;
end;

function TD3FakeMaterials.FindMaterial(const AName: AnsiString): ID3RenderMaterial;
begin
  FAsked.Add(AName);
  if not FMaterials.TryGetValue(AName, Result) then
  begin
    Result := TD3FixedMaterial.Create(TD3FixedMaterial.OpaqueInfo(AName));
    FMaterials.Add(AName, Result);
  end;
end;

end.
