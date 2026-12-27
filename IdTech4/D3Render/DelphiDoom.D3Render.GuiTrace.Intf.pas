{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the trace against the gui surfaces of an  }
{  entity (contract)                                                           }
{                                                                              }
{  Port of Doom 3 (id Software): renderer\RenderWorld.h (guiPoint_t and        }
{  idRenderWorld::GuiTrace).                                                   }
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
unit DelphiDoom.D3Render.GuiTrace.Intf;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3;

type
  /// <summary>
  ///   guiPoint_t: where a trace hit a gui surface, as fractions of the surface (0 .. 1 inside it), and the gui of
  ///   the entity the material names (1 .. 3; 0 for a global gui). X and Y are -1 when nothing is hit
  /// </summary>
  TD3GuiPoint = record
    X: Single;
    Y: Single;
    GuiId: Integer;
    /// <summary>No hit: -1, -1, gui 0</summary>
    class function Miss: TD3GuiPoint; static;
    /// <summary>A gui surface was hit (X is not -1)</summary>
    function IsHit: Boolean;
  end;

  /// <summary>idRenderWorld::GuiTrace</summary>
  // stile-ok: S05 il record e' il risultato dell'interfaccia
  ID3RenderGuiTrace = interface
    ['{5C3A8E17-2D94-4B6F-A0E1-7F48B2C9D356}']
    /// <summary>
    ///   The ray from <c>AStart</c> to <c>AEnd</c> (world coordinates) against the gui surfaces of the entity
    ///   definition <c>AEntityHandle</c>: the first one hit, no occlusion test (the other surfaces are ignored)
    /// </summary>
    function GuiTrace(const AEntityHandle: Integer; const AStart, AEnd: TIdVec3): TD3GuiPoint;
  end;

implementation

{ TD3GuiPoint }

class function TD3GuiPoint.Miss: TD3GuiPoint;
begin
  Result.X := -1;
  Result.Y := -1;
  Result.GuiId := 0;
end;

function TD3GuiPoint.IsHit: Boolean;
begin
  // pt.x != -1 of idPlayer::UpdateFocus
  Result := X <> -1;
end;

end.
