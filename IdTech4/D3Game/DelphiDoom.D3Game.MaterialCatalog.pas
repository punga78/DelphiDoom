{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the collision materials over the          }
{  declarations                                                                }
{                                                                              }
{  Port of Doom 3 (id Software): the uses of declManager->FindMaterial and of  }
{  the material in cm\CollisionModel_load.cpp (content flags, two sided        }
{  polygons, the "_tracemodel" material).                                      }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.MaterialCatalog;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Decl.Intf, DelphiDoom.Collision.Intf,
  DelphiDoom.Collision.Types;

type
  /// <summary>
  ///   <c>ICollisionMaterialCatalog</c> over the declaration manager. The materials given out are copies of what the
  ///   collision code reads, made at the first find and kept for the life of the catalog (a reload of the
  ///   declarations is not followed). A name with no declaration is the default material, as in the original, but
  ///   <c>_tracemodel</c> must be declared.
  ///   <para>The folder of the materials must be registered before a collision manager is made over the catalog (it
  ///   asks for <c>_tracemodel</c> at once), and the catalog must live longer than the models.</para>
  /// </summary>
  TD3MaterialCatalog = class(TInterfacedObject, ICollisionMaterialCatalog)
  strict private
    FFinder: IDeclFinder;
    // by the canonical name of the declaration
    FMaterials: TObjectDictionary<string, TCollisionMaterial>;
    function Convert(const ADecl: IDecl): TCollisionMaterial;
  public
    /// <summary>Over the declarations (the manager)</summary>
    constructor Create(const AFinder: IDeclFinder);
    destructor Destroy; override;
    /// <summary>declManager->FindMaterial; never nil</summary>
    function FindMaterial(const AName: string): TCollisionMaterial;
  end;

implementation

uses
  DelphiDoom.Decl.Types, DelphiDoom.Decl.Material.Intf, DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Game.Types;

const
  STraceModelMaterial = '_tracemodel';
  STraceModelNotFound = '_tracemodel material not found';
  SNotAMaterial = 'TD3MaterialCatalog: ''%s'' is not a parsed material';

constructor TD3MaterialCatalog.Create(const AFinder: IDeclFinder);
begin
  inherited Create;
  FFinder := AFinder;
  FMaterials := TObjectDictionary<string, TCollisionMaterial>.Create([doOwnsValues]);
end;

destructor TD3MaterialCatalog.Destroy;
begin
  FMaterials.Free;
  inherited Destroy;
end;

function TD3MaterialCatalog.FindMaterial(const AName: string): TCollisionMaterial;
var
  LDecl: IDecl;
  LKey: string;
begin
  // the original asks for _tracemodel without making a default and stops if it is not there
  LDecl := FFinder.FindType(DECL_MATERIAL, AnsiString(AName), not SameText(AName, STraceModelMaterial));
  if not Assigned(LDecl) then
    raise ED3GameException.Create(STraceModelNotFound);
  LKey := string(LDecl.GetName);
  if not FMaterials.TryGetValue(LKey, Result) then
  begin
    Result := Convert(LDecl);
    FMaterials.Add(LKey, Result);
  end;
end;

function TD3MaterialCatalog.Convert(const ADecl: IDecl): TCollisionMaterial;
var
  LMaterial: IDeclMaterial;
begin
  if not Supports(ADecl, IDeclMaterial, LMaterial) then
    raise ED3GameException.CreateFmt(SNotAMaterial, [string(ADecl.GetName)]);
  Result := TCollisionMaterial.Create(string(ADecl.GetName), LMaterial.GetContentFlags,
    (LMaterial.GetCullType = TMaterialCullType.TwoSided) or LMaterial.ShouldCreateBackSides,
    (LMaterial.GetSurfaceFlags and SURF_COLLISION) <> 0, LMaterial.GetSurfaceFlags);
end;

end.
