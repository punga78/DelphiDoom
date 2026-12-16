{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the materials of the declaration manager  }
{                                                                              }
{  The frontend finds its materials in the declarations of IdTech4\Decl        }
{  (declManager->FindMaterial). Written for the repository.                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.DeclMaterials;

{$I DelphiDoom.D3Render.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.Decl.Intf, DelphiDoom.D3Render.Material.Intf,
  DelphiDoom.D3Render.Materials.Intf, DelphiDoom.D3Render.Skins.Intf;

type
  /// <summary>
  ///   The materials of a declaration finder: a name that is not declared gives the default material of the
  ///   manager (FindType with MakeDefault), as declManager->FindMaterial does; one object for each name. A
  ///   declaration that is not a material is an error
  /// </summary>
  TD3DeclMaterials = class(TInterfacedObject, ID3RenderMaterials, ID3RenderSkins)
  strict private
    FFinder: IDeclFinder;
    FMaterials: TDictionary<AnsiString, ID3RenderMaterial>;
  public
    /// <summary>The materials of the finder</summary>
    constructor Create(const AFinder: IDeclFinder);
    destructor Destroy; override;
    /// <summary>The material with that name</summary>
    function FindMaterial(const AName: AnsiString): ID3RenderMaterial;
    /// <summary>
    ///   The material the skin declaration gives for this one (declManager->FindSkin, idDeclSkin::RemapShaderBySkin);
    ///   a skin that is not declared changes nothing
    /// </summary>
    function RemapShaderBySkin(const AMaterialName, ASkinName: AnsiString): AnsiString;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Decl.Types, DelphiDoom.Decl.Material.Intf, DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.DeclMaterial, DelphiDoom.Decl.Skin;

const
  SNotAMaterial = 'FindMaterial: %s is not a material';

{ TD3DeclMaterials }

constructor TD3DeclMaterials.Create(const AFinder: IDeclFinder);
begin
  inherited Create;
  FFinder := AFinder;
  FMaterials := TDictionary<AnsiString, ID3RenderMaterial>.Create;
end;

destructor TD3DeclMaterials.Destroy;
begin
  FMaterials.Free;
  inherited Destroy;
end;

function TD3DeclMaterials.FindMaterial(const AName: AnsiString): ID3RenderMaterial;
var
  LDecl: IDecl;
  LMaterial: IDeclMaterial;
  LRegisters: IMaterialRegisters;
begin
  if FMaterials.TryGetValue(AName, Result) then
    Exit;
  LDecl := FFinder.FindType(DECL_MATERIAL, AName, True);
  if not Supports(LDecl, IDeclMaterial, LMaterial) then
    raise ED3RenderException.CreateFmt(SNotAMaterial, [string(AName)]);
  if not Supports(LDecl, IMaterialRegisters, LRegisters) then
    LRegisters := nil;
  Result := TD3DeclMaterial.Create(AName, LMaterial, LRegisters);
  FMaterials.Add(AName, Result);
end;

function TD3DeclMaterials.RemapShaderBySkin(const AMaterialName, ASkinName: AnsiString): AnsiString;
var
  LSkin: IDeclSkin;
  LMaterial: IDecl;
begin
  Result := AMaterialName;
  if (ASkinName = '') or not Supports(FFinder.FindType(DECL_SKIN, ASkinName, False), IDeclSkin, LSkin) then
    Exit;
  LMaterial := LSkin.RemapShaderBySkin(FFinder.FindType(DECL_MATERIAL, AMaterialName, True));
  if Assigned(LMaterial) then
    Result := LMaterial.GetName
  else
    Result := '';
end;

end.
