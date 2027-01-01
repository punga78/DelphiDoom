{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - what the brittle panes ask of the engine  }
{                                                                              }
{  This program is free software; you can redistribute it and/or               }
{  modify it under the terms of the GNU General Public License                 }
{  as published by the Free Software Foundation; either version 2              }
{  of the License, or (at your option) any later version.                      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.Fracture.Services;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Collision.Intf, DelphiDoom.Models.Static.MaterialInfo.Intf, DelphiDoom.D3Game.GravityCVar.Intf,
  DelphiDoom.D3Game.FxRenderModels.Intf;

type
  /// <summary>What <c>idBrittleFracture</c> asks of the engine; every part may be nil</summary>
  TD3FractureServices = record
    /// <summary>g_gravity; nil: the default gravity</summary>
    Gravity: ID3GravityCVar;
    /// <summary>
    ///   The render models by name, with their triangles; nil, or a model without triangles: the pane is not cut and
    ///   breaks as a whole
    /// </summary>
    RenderModels: ID3FxRenderModels;
    /// <summary>The contents of the material of the pane; nil: the contents of its clip model stay</summary>
    Materials: ICollisionMaterialCatalog;
    /// <summary>Whether a material is drawn from both sides; nil: from the front only</summary>
    MaterialInfo: IStaticMaterialInfo;
  end;

implementation

end.
