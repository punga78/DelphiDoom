{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the materials of the declarations by name      }
{                                                                              }
{  declManager->FindMaterial for the backend: a declaration finder of          }
{  IdTech4\Decl and the image resolver. Written for the repository.            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.DeclMaterials;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Generics.Collections,
  DelphiDoom.Decl.Intf,
  DelphiDoom.D3Backend.ImageResolver.Intf,
  DelphiDoom.D3Backend.Material.Intf,
  DelphiDoom.D3Backend.Materials.Intf;

type
  /// <summary>
  ///   The materials of a declaration finder (FindType with MakeDefault, as declManager->FindMaterial: a name that is
  ///   not declared gives the default material), one TD3BackendDeclMaterial for each name. A declaration that is not
  ///   a material is an ED3BackendException
  /// </summary>
  TD3BackendDeclMaterials = class(TInterfacedObject, ID3BackendMaterials)
  strict private
    FFinder: IDeclFinder;
    FImages: ID3BackendImageResolver;
    FMaterials: TDictionary<AnsiString, ID3BackendMaterial>;
  public
    /// <summary>
    ///   The materials of <c>AFinder</c> (EArgumentNilException if nil); <c>AImages</c> may be nil (no stage has an
    ///   image)
    /// </summary>
    constructor Create(const AFinder: IDeclFinder; const AImages: ID3BackendImageResolver);
    destructor Destroy; override;
    /// <summary>The material with that name (never nil)</summary>
    function FindMaterial(const AName: AnsiString): ID3BackendMaterial;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Decl.Types,
  DelphiDoom.Decl.Material.Intf,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.DeclMaterial;

resourcestring
  SDeclMaterialsFinderNil = 'The materials of the backend need a declaration finder';
  SDeclMaterialsNotAMaterial = 'FindMaterial: %s is not a material';

{ TD3BackendDeclMaterials }

constructor TD3BackendDeclMaterials.Create(const AFinder: IDeclFinder; const AImages: ID3BackendImageResolver);
begin
  inherited Create;
  if not Assigned(AFinder) then
    raise EArgumentNilException.Create(SDeclMaterialsFinderNil);
  FFinder := AFinder;
  FImages := AImages;
  FMaterials := TDictionary<AnsiString, ID3BackendMaterial>.Create;
end;

destructor TD3BackendDeclMaterials.Destroy;
begin
  FMaterials.Free;
  inherited Destroy;
end;

function TD3BackendDeclMaterials.FindMaterial(const AName: AnsiString): ID3BackendMaterial;
var
  LMaterial: IDeclMaterial;
begin
  if FMaterials.TryGetValue(AName, Result) then
    Exit;
  if not Supports(FFinder.FindType(DECL_MATERIAL, AName, True), IDeclMaterial, LMaterial) then
    raise ED3BackendException.CreateFmt(SDeclMaterialsNotAMaterial, [string(AName)]);
  Result := TD3BackendDeclMaterial.Create(AName, LMaterial, FImages);
  FMaterials.Add(AName, Result);
end;

end.
