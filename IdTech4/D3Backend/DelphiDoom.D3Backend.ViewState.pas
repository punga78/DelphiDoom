{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the state of the backend between the passes    }
{                                                                              }
{  Port of the members of backEndState_t (tr_local.h) that the view and the    }
{  depth fill share, apart from glState (ID3GlState), of the Doom 3 GPL        }
{  Source Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media       }
{  company. This unit is derived from the Doom 3 GPL source code and is        }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.ViewState;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Backend.View.Types;

type
  /// <summary>
  ///   The members of the global backEnd that the passes share: the view being drawn, the space and the scissor last
  ///   set, the light scale, and the frame. One instance per backend, given to every pass
  /// </summary>
  TD3BackendViewState = class sealed
  strict private
    FView: TD3BackendView;
    FCurrentSpace: Integer;
    FCurrentScissor: TD3ScreenRect;
    FDepthFunc: Integer;
    FLightScale: Single;
    FOverBright: Single;
    FCurrentRenderCopied: Boolean;
    FFrameCount: Integer;
    FViewportOffsetX: Integer;
    FViewportOffsetY: Integer;
  public
    /// <summary>No view; the current space none; the scales 1</summary>
    constructor Create;
    /// <summary>backEnd.viewDef</summary>
    property View: TD3BackendView read FView write FView;
    /// <summary>backEnd.currentSpace: an index of View.Spaces, D3_NO_SPACE before the first surface of a list</summary>
    property CurrentSpace: Integer read FCurrentSpace write FCurrentSpace;
    /// <summary>backEnd.currentScissor</summary>
    property CurrentScissor: TD3ScreenRect read FCurrentScissor write FCurrentScissor;
    /// <summary>backEnd.depthFunc (GLS_DEPTHFUNC_EQUAL for the light passes)</summary>
    property DepthFunc: Integer read FDepthFunc write FDepthFunc;
    /// <summary>backEnd.lightScale</summary>
    property LightScale: Single read FLightScale write FLightScale;
    /// <summary>backEnd.overBright</summary>
    property OverBright: Single read FOverBright write FOverBright;
    /// <summary>backEnd.currentRenderCopied</summary>
    property CurrentRenderCopied: Boolean read FCurrentRenderCopied write FCurrentRenderCopied;
    /// <summary>backEnd.frameCount (setBufferCommand_t.frameCount)</summary>
    property FrameCount: Integer read FFrameCount write FFrameCount;
    /// <summary>tr.viewportOffset[0]: added to the viewport and the scissor of RB_BeginDrawingView</summary>
    property ViewportOffsetX: Integer read FViewportOffsetX write FViewportOffsetX;
    /// <summary>tr.viewportOffset[1]</summary>
    property ViewportOffsetY: Integer read FViewportOffsetY write FViewportOffsetY;
  end;

implementation

{ TD3BackendViewState }

constructor TD3BackendViewState.Create;
begin
  inherited Create;
  FCurrentSpace := D3_NO_SPACE;
  FLightScale := 1;
  FOverBright := 1;
end;

end.
