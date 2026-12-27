{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - a gui drawn on a surface                  }
{                                                                              }
{  Port of R_RenderGuiSurf (tr_guisurf.cpp) of the Doom 3 GPL Source Code,     }
{  without R_AddDrawSurf of what the gui model emits. Copyright (C)            }
{  1999-2011 id Software LLC, a ZeniMax Media company.                         }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.GuiSurfaceRenderer;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Models.Static.Types, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.GuiModel.Types,
  DelphiDoom.D3Render.GuiModel, DelphiDoom.D3Render.RenderGui.Intf;

const
  /// <summary>
  ///   The depth of guis drawn inside guis that R_RenderGuiSurf allows (tr.guiRecursionLevel == 4 stops)
  /// </summary>
  D3_MAX_GUI_RECURSION = 4;

type
  /// <summary>
  ///   R_RenderGuiSurf: the texture space of the surface, the matrix of the gui, a cleared gui model, the gui redrawn
  ///   at the time of the view, the surfaces the model emits (returned: R_AddDrawSurf of them is not done here, so a
  ///   gui of a gui is never reached from this class), the model cleared again. The gui model (tr.guiModel) is not
  ///   owned. r_skipGuiShaders 1 is <c>SkipGuiShaders</c>
  /// </summary>
  TD3GuiSurfaceRenderer = class
  strict private
    FModel: TD3GuiModel;
    FRecursionLevel: Integer;
    FGuiSurfaces: Integer;
    FSkipGuiShaders: Boolean;
  public
    /// <summary>EArgumentNilException when the model is nil</summary>
    constructor Create(const AModel: TD3GuiModel);
    /// <summary>
    ///   Draws the gui on the surface (its vertexes and indexes in the space of ASurfaceModelMatrix); AWorldModelView
    ///   is the model view matrix of the world space of the view. Nothing (an empty array) with SkipGuiShaders, at
    ///   the fourth level of recursion or for a nil gui; otherwise the count of gui surfaces grows (tr.pc.c_guiSurfs)
    /// </summary>
    function Render(const AGui: ID3RenderGui; const AVerts: array of TStaticDrawVert;
      const AIndexes: array of Integer; const ASurfaceModelMatrix, AWorldModelView: TD3Matrix4;
      const AWeaponDepthHack: Boolean; const ATime: Integer): TArray<TD3GuiEmittedSurface>;
    /// <summary>tr.pc.c_guiSurfs: the guis drawn on surfaces so far</summary>
    property GuiSurfaces: Integer read FGuiSurfaces;
    /// <summary>
    ///   tr.guiRecursionLevel: the guis being drawn now; a caller that adds the emitted surfaces to the view (and so
    ///   may reach a gui inside a gui) keeps it, Render raises and lowers it around the redraw
    /// </summary>
    property RecursionLevel: Integer read FRecursionLevel write FRecursionLevel;
    /// <summary>r_skipGuiShaders 1: no gui is drawn on a surface (for testing the performance hit)</summary>
    property SkipGuiShaders: Boolean read FSkipGuiShaders write FSkipGuiShaders;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Render.GuiSurfaceAxis;

{ TD3GuiSurfaceRenderer }

constructor TD3GuiSurfaceRenderer.Create(const AModel: TD3GuiModel);
begin
  inherited Create;
  if not Assigned(AModel) then
    raise EArgumentNilException.Create('AModel');
  FModel := AModel;
end;

function TD3GuiSurfaceRenderer.Render(const AGui: ID3RenderGui; const AVerts: array of TStaticDrawVert;
  const AIndexes: array of Integer; const ASurfaceModelMatrix, AWorldModelView: TD3Matrix4;
  const AWeaponDepthHack: Boolean; const ATime: Integer): TArray<TD3GuiEmittedSurface>;
var
  LOrigin: TIdVec3;
  LAxis: TD3GuiTextureAxis;
  LModelMatrix: TD3Matrix4;
begin
  Result := nil;
  // for testing the performance hit; don't allow an infinite recursion loop
  if FSkipGuiShaders or (FRecursionLevel = D3_MAX_GUI_RECURSION) or not Assigned(AGui) then
    Exit;
  Inc(FGuiSurfaces);

  // create the new matrix to draw on this surface
  LOrigin := TIdVec3.Create(0, 0, 0);
  TD3GuiSurfaceAxis.SurfaceToTextureAxis(AVerts, AIndexes, LOrigin, LAxis);
  LModelMatrix := TD3GuiSurfaceAxis.GuiModelMatrix(LOrigin, LAxis, ASurfaceModelMatrix);

  Inc(FRecursionLevel);
  try
    // call the gui, which will call the 2D drawing functions
    FModel.Clear;
    AGui.Redraw(ATime);
    Result := FModel.EmitToView(LModelMatrix, AWorldModelView, AWeaponDepthHack);
    FModel.Clear;
  finally
    Dec(FRecursionLevel);
  end;
end;

end.
