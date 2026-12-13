{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - what finishing a model asks to the        }
{  declarations                                                                }
{                                                                              }
{  Port of Doom 3 (id Software): the uses of the material of a surface in       }
{  idRenderModelStatic::FinishSurfaces (renderer\Model.cpp).                   }
{                                                                              }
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
unit DelphiDoom.D3Game.StaticMaterialInfo;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Decl.Intf, DelphiDoom.Decl.Material.Intf, DelphiDoom.Models.Static.MaterialInfo.Intf;

type
  /// <summary><c>IStaticMaterialInfo</c> over the declaration manager</summary>
  TD3StaticMaterialInfo = class(TInterfacedObject, IStaticMaterialInfo)
  strict private
    FFinder: IDeclFinder;
    function FindMaterial(const AName: AnsiString; out AMaterial: IDeclMaterial): Boolean;
  public
    /// <summary>Over the declarations (the manager)</summary>
    constructor Create(const AFinder: IDeclFinder);
    /// <summary>idMaterial::ShouldCreateBackSides</summary>
    function ShouldCreateBackSides(const AMaterialName: AnsiString): Boolean;
    /// <summary>idMaterial::UseUnsmoothedTangents</summary>
    function UseUnsmoothedTangents(const AMaterialName: AnsiString): Boolean;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Decl.Types;

constructor TD3StaticMaterialInfo.Create(const AFinder: IDeclFinder);
begin
  inherited Create;
  FFinder := AFinder;
end;

function TD3StaticMaterialInfo.FindMaterial(const AName: AnsiString; out AMaterial: IDeclMaterial): Boolean;
begin
  Result := Supports(FFinder.FindType(DECL_MATERIAL, AName, True), IDeclMaterial, AMaterial);
end;

function TD3StaticMaterialInfo.ShouldCreateBackSides(const AMaterialName: AnsiString): Boolean;
var
  LMaterial: IDeclMaterial;
begin
  Result := FindMaterial(AMaterialName, LMaterial) and LMaterial.ShouldCreateBackSides;
end;

function TD3StaticMaterialInfo.UseUnsmoothedTangents(const AMaterialName: AnsiString): Boolean;
var
  LMaterial: IDeclMaterial;
begin
  Result := FindMaterial(AMaterialName, LMaterial) and LMaterial.UseUnsmoothedTangents;
end;

end.
