{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - a portal seen from one area (portal_t)    }
{                                                                              }
{  Port of portal_t (RenderWorld_local.h) of the Doom 3 GPL Source Code.       }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company. This      }
{  unit is derived from the Doom 3 GPL source code and is therefore available  }
{  under the GNU General Public License, version 3 or (at your option) any     }
{  later version, with the additional terms of the Doom 3 Source Code License  }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.Portal;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Plane, DelphiDoom.Geometry.Winding;

type
  /// <summary>
  ///   One side of an inter-area portal (portal_t): the area it leads to, the winding (counter clockwise seen from
  ///   the area that has it), its plane (the view must be on the positive side to cross) and the index of the
  ///   double portal it belongs to. The portal owns its winding: the second side has a reversed copy, the original
  ///   a reversed winding of its own (<c>idWinding::Reverse</c>)
  /// </summary>
  TD3Portal = class
  strict private
    FIntoArea: Integer;
    FWinding: TGeoWinding;
    FPlane: TGeoPlane;
    FDoublePortal: Integer;
  public
    /// <summary>A side that leads into the area, over these points (copied); the plane comes from the winding</summary>
    constructor Create(const AIntoArea, ADoublePortal: Integer; const APoints: array of TGeoVec3);
    destructor Destroy; override;
    /// <summary>The area this portal leads to</summary>
    property IntoArea: Integer read FIntoArea;
    /// <summary>The winding of the portal (owned)</summary>
    property Winding: TGeoWinding read FWinding;
    /// <summary>The plane of the winding (idWinding::GetPlane)</summary>
    property Plane: TGeoPlane read FPlane;
    /// <summary>The index of the double portal (the handle of the portal minus one)</summary>
    property DoublePortal: Integer read FDoublePortal;
  end;

implementation

{ TD3Portal }

constructor TD3Portal.Create(const AIntoArea, ADoublePortal: Integer; const APoints: array of TGeoVec3);
begin
  inherited Create;
  FIntoArea := AIntoArea;
  FDoublePortal := ADoublePortal;
  FWinding := TGeoWinding.Create(APoints);
  FWinding.GetPlane(FPlane);
end;

destructor TD3Portal.Destroy;
begin
  FWinding.Free;
  inherited Destroy;
end;

end.
