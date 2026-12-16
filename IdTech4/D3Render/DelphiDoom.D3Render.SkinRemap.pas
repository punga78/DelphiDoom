{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the material of a surface of an entity    }
{                                                                              }
{  Port of R_RemapShaderBySkin (tr_light.cpp) of the Doom 3 GPL Source Code.   }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company. This      }
{  unit is derived from the Doom 3 GPL source code and is therefore available  }
{  under the GNU General Public License, version 3 or (at your option) any     }
{  later version, with the additional terms of the Doom 3 Source Code License  }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.SkinRemap;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Material.Intf, DelphiDoom.D3Render.Materials.Intf;

type
  /// <summary>
  ///   R_RemapShaderBySkin: the material a surface of an entity is drawn and lit with. A material that is not drawn
  ///   (collision hulls) is never remapped; the custom shader of the entity wins (a deforming surface then has no
  ///   material, so that the highlight overlay does not draw the autosprite); then the skin of the entity, if the
  ///   materials have skins (<c>ID3RenderSkins</c>). A nil result means the surface is skipped
  /// </summary>
  TD3SkinRemap = class sealed
  public
    /// <summary>The material of the surface named <c>AMaterialName</c> for an entity with these parameters</summary>
    class function ShaderFor(const AMaterials: ID3RenderMaterials; const AMaterialName: AnsiString;
      const AParms: TD3RenderEntityParms): ID3RenderMaterial; static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Render.Skins.Intf;

{ TD3SkinRemap }

class function TD3SkinRemap.ShaderFor(const AMaterials: ID3RenderMaterials; const AMaterialName: AnsiString;
  const AParms: TD3RenderEntityParms): ID3RenderMaterial;
var
  LSkins: ID3RenderSkins;
  LName: AnsiString;
begin
  Result := AMaterials.FindMaterial(AMaterialName);
  if not Assigned(Result) or ((AParms.CustomShader = '') and (AParms.CustomSkin = '')) then
    Exit;
  // never remap surfaces that were originally nodraw, like collision hulls
  if not Result.Info.IsDrawn then
    Exit;
  if AParms.CustomShader <> '' then
  begin
    // this is sort of a hack, but cause deformed surfaces to map to empty surfaces, so the item highlight overlay
    // doesn't highlight the autosprite surface
    if Result.Info.HasDeform then
      Exit(nil);
    Exit(AMaterials.FindMaterial(AParms.CustomShader));
  end;
  if not Supports(AMaterials, ID3RenderSkins, LSkins) then
    Exit;
  LName := LSkins.RemapShaderBySkin(AMaterialName, AParms.CustomSkin);
  if LName = '' then
    Exit(nil);
  if LName <> AMaterialName then
    Result := AMaterials.FindMaterial(LName);
end;

end.
