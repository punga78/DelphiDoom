{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - an entity in a view                       }
{                                                                              }
{  Port of viewEntity_t (tr_local.h) without the matrices of the backend, of   }
{  the Doom 3 GPL Source Code. Copyright (C) 1999-2011 id Software LLC, a      }
{  ZeniMax Media company. This unit is derived from the Doom 3 GPL source      }
{  code and is therefore available under the GNU General Public License,       }
{  version 3 or (at your option) any later version, with the additional terms  }
{  of the Doom 3 Source Code License (Reference\doom3\COPYING.txt:             }
{  preservation of legal notices and trademarks, no use of the licensors'      }
{  names for publicity, warranty disclaimer). The repository as a whole is     }
{  GPL v2 or later.                                                            }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.ViewEntity;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.D3Render.Types, DelphiDoom.D3Render.ScreenRect, DelphiDoom.D3Render.EntityDef;

type
  /// <summary>
  ///   An entity in a view (viewEntity_t): the definition, the scissor (empty for an entity that is only there to
  ///   cast shadows) and the model matrix (R_SetEntityDefViewEntity). The definition is not owned
  /// </summary>
  TD3ViewEntity = class
  strict private
    FDef: TD3RenderEntityLocal;
    FModelMatrix: TD3Matrix4;
  public
    /// <summary>The scissor, widened by the portal stacks that see the entity</summary>
    ScissorRect: TD3ScreenRect;
    /// <summary>An entity of the view with an empty scissor</summary>
    constructor Create(const ADef: TD3RenderEntityLocal);
    /// <summary>The definition</summary>
    property Def: TD3RenderEntityLocal read FDef;
    /// <summary>The model matrix of the definition</summary>
    property ModelMatrix: TD3Matrix4 read FModelMatrix;
  end;

implementation

uses
  DelphiDoom.D3Render.Transform;

{ TD3ViewEntity }

constructor TD3ViewEntity.Create(const ADef: TD3RenderEntityLocal);
begin
  inherited Create;
  FDef := ADef;
  // the scissorRect will be expanded as the model bounds is accepted into visible portal chains
  ScissorRect.Clear;
  FModelMatrix := TD3Transform.AxisToModelMatrix(ADef.Parms.Axis, ADef.Parms.Origin);
end;

end.
