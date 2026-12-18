{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the screen wipe with the software renderer             }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.Wipe;

{$I Doom32.inc}

interface

uses
  d_delphi,
  DelphiDoom.Imaging.Intf,
  DelphiDoom.Imaging.ImagingMeltWipe.Intf,
  DelphiDoom.Engine.Renderer.Wipe.Intf;

type
  /// <summary>
  ///   IEngineRendererWipe of the software renderer: the text of the branches without OPENGL of
  ///   f_wipe.pas. The melt draws on screen32
  /// </summary>
  TEngineRendererWipe = class(TInterfacedObject, IEngineRendererWipe)
  public
    /// <summary>I_ReadScreen32 of i_video</summary>
    procedure ReadScreen(const ADestination: PLongWordArray);
    /// <summary>The melt on screen32, rows of SCREENWIDTH pixels, no alpha</summary>
    procedure StartMelt(const AMelt: IImagingMeltWipe; const AStart, AEnd: PLongWordArray);
    /// <summary>True</summary>
    function RunsCustomWipe: Boolean;
  end;

implementation

uses
  doomdef,
  i_video,
  DelphiDoom.Imaging.Types,
  v_data;

{ TEngineRendererWipe }

procedure TEngineRendererWipe.ReadScreen(const ADestination: PLongWordArray);
begin
  TVideoOutputRoutines.I_ReadScreen32(ADestination);
end;

procedure TEngineRendererWipe.StartMelt(const AMelt: IImagingMeltWipe; const AStart, AEnd: PLongWordArray);
var
  LSettings: TImagingWipeSettings;
begin
  LSettings.Width := TGameDefState.SCREENWIDTH;
  LSettings.Height := TGameDefState.SCREENHEIGHT;
  LSettings.DestinationPitch := TGameDefState.SCREENWIDTH;
  LSettings.AlphaMask := 0;
  AMelt.StartOnBuffers(LSettings, @AStart[0], @AEnd[0], @TVideoDataRoutines.screen32[0]);
end;

function TEngineRendererWipe.RunsCustomWipe: Boolean;
begin
  Result := True;
end;

end.
