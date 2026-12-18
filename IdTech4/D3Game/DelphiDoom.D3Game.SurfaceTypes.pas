{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the names of the surface types           }
{                                                                              }
{  Port of Doom 3 (id Software): game\Game_local.cpp                           }
{  (idGameLocal::sufaceTypeNames) and renderer\Material.h                      }
{  (idMaterial::GetSurfaceType).                                               }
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
unit DelphiDoom.D3Game.SurfaceTypes;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Collision.Types;

type
  /// <summary>
  ///   The surface types of the materials as the game names them in its keys (<c>snd_metal</c>,
  ///   <c>mtr_wound_flesh</c>...). No state
  /// </summary>
  TD3SurfaceTypes = class sealed
  public
    /// <summary>idGameLocal::sufaceTypeNames[ type ]: <c>none</c>, <c>metal</c>... <c>surftype15</c></summary>
    class function Name(const ASurfaceType: Integer): AnsiString; static;
    /// <summary>idMaterial::GetSurfaceType of the material of a collision (which must not be nil)</summary>
    class function OfMaterial(const AMaterial: TCollisionMaterial): Integer; static;
    /// <summary>The surface type of the material, <c>ADefault</c> for no material</summary>
    class function OfMaterialOr(const AMaterial: TCollisionMaterial; const ADefault: Integer): Integer; static;
    /// <summary>SURF_NOIMPACT: the material asks projectiles not to explode on it (false for no material)</summary>
    class function IsNoImpact(const AMaterial: TCollisionMaterial): Boolean; static;
  end;

implementation

uses
  DelphiDoom.Decl.Material.Types;

const
  // idGameLocal::sufaceTypeNames, MAX_SURFACE_TYPES entries
  SURFACE_TYPE_NAMES: array[0..SURF_TYPE_MASK] of AnsiString = (
    'none', 'metal', 'stone', 'flesh', 'wood', 'cardboard', 'liquid', 'glass', 'plastic',
    'ricochet', 'surftype10', 'surftype11', 'surftype12', 'surftype13', 'surftype14', 'surftype15');

class function TD3SurfaceTypes.Name(const ASurfaceType: Integer): AnsiString;
begin
  Result := SURFACE_TYPE_NAMES[ASurfaceType and SURF_TYPE_MASK];
end;

class function TD3SurfaceTypes.OfMaterial(const AMaterial: TCollisionMaterial): Integer;
begin
  Result := AMaterial.SurfaceFlags and SURF_TYPE_MASK;
end;

class function TD3SurfaceTypes.OfMaterialOr(const AMaterial: TCollisionMaterial; const ADefault: Integer): Integer;
begin
  if Assigned(AMaterial) then
    Result := OfMaterial(AMaterial)
  else
    Result := ADefault;
end;

class function TD3SurfaceTypes.IsNoImpact(const AMaterial: TCollisionMaterial): Boolean;
begin
  Result := Assigned(AMaterial) and ((AMaterial.SurfaceFlags and SURF_NOIMPACT) <> 0);
end;

end.
