{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the depth hacks of the weapons and the models  }
{                                                                              }
{  Port of RB_EnterWeaponDepthHack, RB_EnterModelDepthHack and                 }
{  RB_LeaveDepthHack (tr_render.cpp) of the Doom 3 GPL Source Code. Copyright  }
{  (C) 1999-2011 id Software LLC, a ZeniMax Media company. This unit is        }
{  derived from the Doom 3 GPL source code and is therefore available under    }
{  the GNU General Public License, version 3 or (at your option) any later     }
{  version, with the additional terms of the Doom 3 Source Code License        }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.DepthHack;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.View.Types;

type
  /// <summary>
  ///   The depth hacks of a space: the projection of the view pulled closer and the depth range changed, then put
  ///   back. Shared by the list (RB_RenderDrawSurfListWithFunction) and the chain
  ///   (RB_RenderDrawSurfChainWithFunction) of surfaces
  /// </summary>
  TD3DepthHack = class sealed
  public
    /// <summary>RB_EnterWeaponDepthHack: the depth range halved, the projection with its [14] times 0.25</summary>
    class procedure EnterWeapon(const ADevice: ID3GlDevice; const AView: TD3BackendView); static;
    /// <summary>RB_EnterModelDepthHack: the projection with ADepth subtracted from its [14]</summary>
    class procedure EnterModel(const ADevice: ID3GlDevice; const AView: TD3BackendView; const ADepth: Single);
      static;
    /// <summary>RB_LeaveDepthHack: the full depth range and the projection of the view</summary>
    class procedure Leave(const ADevice: ID3GlDevice; const AView: TD3BackendView); static;
  end;

implementation

uses
  dglOpenGL,
  DelphiDoom.D3Render.Types;

{ TD3DepthHack }

class procedure TD3DepthHack.EnterWeapon(const ADevice: ID3GlDevice; const AView: TD3BackendView);
var
  LMatrix: TD3Matrix4;
begin
  ADevice.DepthRange(0, 0.5);

  LMatrix := AView.ProjectionMatrix;
  LMatrix[14] := LMatrix[14] * 0.25;

  ADevice.MatrixMode(GL_PROJECTION);
  ADevice.LoadMatrixf(@LMatrix[0]);
  ADevice.MatrixMode(GL_MODELVIEW);
end;

class procedure TD3DepthHack.EnterModel(const ADevice: ID3GlDevice; const AView: TD3BackendView;
  const ADepth: Single);
var
  LMatrix: TD3Matrix4;
begin
  ADevice.DepthRange(0, 1);

  LMatrix := AView.ProjectionMatrix;
  LMatrix[14] := LMatrix[14] - ADepth;

  ADevice.MatrixMode(GL_PROJECTION);
  ADevice.LoadMatrixf(@LMatrix[0]);
  ADevice.MatrixMode(GL_MODELVIEW);
end;

class procedure TD3DepthHack.Leave(const ADevice: ID3GlDevice; const AView: TD3BackendView);
var
  LMatrix: TD3Matrix4;
begin
  ADevice.DepthRange(0, 1);

  LMatrix := AView.ProjectionMatrix;
  ADevice.MatrixMode(GL_PROJECTION);
  ADevice.LoadMatrixf(@LMatrix[0]);
  ADevice.MatrixMode(GL_MODELVIEW);
end;

end.
