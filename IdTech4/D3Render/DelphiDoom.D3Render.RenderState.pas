{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the counters of the render system         }
{                                                                              }
{  Port of the counters of idRenderSystemLocal that the frontend reads         }
{  (tr.viewCount, tr.frameCount, tr.sortOffset in tr_local.h, R_AddDrawSurf    }
{  in tr_light.cpp) of the Doom 3 GPL Source Code. Copyright (C) 1999-2011 id  }
{  Software LLC, a ZeniMax Media company. This unit is derived from the Doom 3 }
{  GPL source code and is therefore available under the GNU General Public     }
{  License, version 3 or (at your option) any later version, with the          }
{  additional terms of the Doom 3 Source Code License                          }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.RenderState;

{$I DelphiDoom.D3Render.inc}

interface

type
  /// <summary>
  ///   The counters the original keeps in the global <c>tr</c>: the number of the view (a definition with the same
  ///   number is in the view), of the frame (a dynamic model made in this frame is kept) and the offset added to
  ///   the sort of every draw surface so that surfaces with the same sort keep the order they were added in. One
  ///   object for a world, given to the frontend: no global
  /// </summary>
  TD3RenderState = class
  strict private
    FViewCount: Integer;
    FFrameCount: Integer;
    FSortOffset: Single;
  public
    /// <summary>A new view: the view count goes up and the sort offset goes back to 0 (R_RenderView)</summary>
    procedure BeginView;
    /// <summary>A new frame (R_ToggleSmpFrame / BeginFrame)</summary>
    procedure BeginFrame;
    /// <summary>
    ///   The sort of the next draw surface (shader->GetSort() + tr.sortOffset in single precision), then the offset
    ///   grows by 0.000001 (single precision, rounded at every step)
    /// </summary>
    function NextSort(const AMaterialSort: Single): Single;
    /// <summary>tr.viewCount</summary>
    property ViewCount: Integer read FViewCount;
    /// <summary>tr.frameCount</summary>
    property FrameCount: Integer read FFrameCount;
    /// <summary>tr.sortOffset</summary>
    property SortOffset: Single read FSortOffset;
  end;

implementation

const
  // bumping this offset each time causes surfaces with equal sort orders to still deterministically draw in the
  // order they are added
  SORT_STEP: Single = 0.000001;

{ TD3RenderState }

procedure TD3RenderState.BeginView;
begin
  Inc(FViewCount);
  FSortOffset := 0;
end;

procedure TD3RenderState.BeginFrame;
begin
  Inc(FFrameCount);
end;

function TD3RenderState.NextSort(const AMaterialSort: Single): Single;
begin
  Result := AMaterialSort + FSortOffset;
  FSortOffset := FSortOffset + SORT_STEP;
end;

end.
