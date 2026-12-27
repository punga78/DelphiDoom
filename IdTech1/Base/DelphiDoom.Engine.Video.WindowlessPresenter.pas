{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the frame presenter of a run without a window          }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Video.WindowlessPresenter;

{$I Doom32.inc}

interface

uses
  System.Types,
  DelphiDoom.Engine.Video.FramePresenter.Intf;

type
  /// <summary>
  ///   The frame presenter of a run without a window (-nowindow, issue #47): the frame is drawn in memory as
  ///   always (the parity tools read it there) and is not shown anywhere
  /// </summary>
  TEngineWindowlessFramePresenter = class(TInterfacedObject, IEngineFramePresenter)
  public
    /// <summary>Shows nothing</summary>
    procedure Present(AFrame: Pointer; AWidth, AHeight: Integer; const ADestination: TRect; ATimes: Integer);
  end;

implementation

{ TEngineWindowlessFramePresenter }

procedure TEngineWindowlessFramePresenter.Present(AFrame: Pointer; AWidth, AHeight: Integer;
  const ADestination: TRect; ATimes: Integer);
begin
  // no window: the frame stays in memory
end;

end.
