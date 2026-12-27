{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the resolution of the screen of a run without a window }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Video.WindowlessResolution;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Video.FramePresenter.Intf;

type
  /// <summary>
  ///   The resolution of the screen of a run without a window (-nowindow, issue #47): the exclusive full screen
  ///   of the configuration never changes the resolution of the desktop. The change is said to work, so the
  ///   video keeps the mode of the configuration (a failure would turn it into the shared full screen and the
  ///   configuration would be saved so)
  /// </summary>
  TEngineWindowlessResolution = class(TInterfacedObject, IEngineDisplayResolution)
  public
    /// <summary>Changes nothing and returns True</summary>
    function Change(AWidth, AHeight: Integer): Boolean;
    /// <summary>Nothing to put back</summary>
    procedure Restore;
  end;

implementation

{ TEngineWindowlessResolution }

function TEngineWindowlessResolution.Change(AWidth, AHeight: Integer): Boolean;
begin
  Result := True;
end;

procedure TEngineWindowlessResolution.Restore;
begin
  // the desktop was never changed
end;

end.
