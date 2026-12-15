{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the video of the software renderer                     }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Video.DisplayOutput;

{$I Doom32.inc}

interface

uses
  d_delphi,
  DelphiDoom.Engine.Video.DisplayOutput.Intf;

type
  /// <summary>
  ///   IEngineDisplayOutput over i_video.pas
  ///   (the OpenGL versions use TEngineGlDisplayOutput)
  /// </summary>
  TEngineDisplayOutput = class(TInterfacedObject, IEngineDisplayOutput)
  public
    /// <summary>I_SetPalette</summary>
    procedure SetPalette(const APalette: PByteArray);
    /// <summary>I_ReadScreen32</summary>
    procedure ReadScreen32(const ADestination: Pointer);
    /// <summary>False: the screen of the software renderer starts from the top row</summary>
    function IsScreenBottomUp: Boolean;
    /// <summary>I_ShutDownGraphics</summary>
    procedure ShutDownGraphics;
  end;

implementation

uses
  i_video;

{ TEngineDisplayOutput }

procedure TEngineDisplayOutput.SetPalette(const APalette: PByteArray);
begin
  TVideoOutputRoutines.I_SetPalette(APalette);
end;

procedure TEngineDisplayOutput.ReadScreen32(const ADestination: Pointer);
begin
  TVideoOutputRoutines.I_ReadScreen32(ADestination);
end;

function TEngineDisplayOutput.IsScreenBottomUp: Boolean;
begin
  Result := False;
end;

procedure TEngineDisplayOutput.ShutDownGraphics;
begin
  TVideoOutputRoutines.I_ShutDownGraphics;
end;

end.
