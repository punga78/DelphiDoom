{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - II3dModelRenderer                           }
{  Copyright (C) 1995 by Noriaworks                                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.I3dModelRenderer.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils, DelphiDoom.Models.Types, DelphiDoom.Models.I3d.Types, DelphiDoom.Models.Intf,
  DelphiDoom.Models.I3d.Intf, DelphiDoom.Models.I3dRenderTarget.Intf;

type
  /// <summary>Draws an I3D model on a target (the old RenderGL)</summary>
  II3dModelRenderer = interface
    ['{6C92F3A8-D157-4E0B-8B43-A5F7E1C90D26}']
    /// <summary>
    ///   Sends the faces of the model to the target: the vertexes in the placement, the faces
    ///   that are hidden or equal to ASelectedFace (-1 for none) skipped, the first 64 faces of a
    ///   car turned as the tire state says. Gives the number of triangles drawn.
    /// </summary>
    function Render(const AModel: II3dModel; const ATarget: II3dRenderTarget;
      const APlacement: TModelPlacement; const ASelectedFace: Integer;
      const ATires: TI3dTireState): Integer;
  end;

implementation

end.
