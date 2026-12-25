{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the screen wipe with the OpenGL renderer               }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.GlRendererWipe;

{$I Doom32.inc}

interface

uses
  d_delphi,
  DelphiDoom.Imaging.Intf,
  DelphiDoom.Imaging.ImagingMeltWipe.Intf,
  DelphiDoom.Engine.Renderer.Wipe.Intf;

type
  /// <summary>
  ///   IEngineRendererWipe of the OpenGL renderer: the text of the branches with OPENGL of
  ///   f_wipe.pas. The melt draws on w_screen32 of TWipeScreenData of f_wipe (rows of a power of
  ///   two, with alpha), that TEngineGlFrameEnder loads as a texture
  /// </summary>
  TEngineGlRendererWipe = class(TInterfacedObject, IEngineRendererWipe)
  strict private
    class function PowerOfTwo(const AValue: Integer): Integer; static;
  public
    /// <summary>I_ReadScreen32 of gl_main, then the rows upside down (I_ReverseScreen)</summary>
    procedure ReadScreen(const ADestination: PLongWordArray);
    /// <summary>
    ///   The melt on w_screen32 (allocated the first time), rows of WIPESCREENWIDTH pixels,
    ///   opaque alpha
    /// </summary>
    procedure StartMelt(const AMelt: IImagingMeltWipe; const AStart, AEnd: PLongWordArray);
    /// <summary>False: OpenGL always melts</summary>
    function RunsCustomWipe: Boolean;
  end;

implementation

uses
  doomdef,
  f_wipe,
  gl_main,
  DelphiDoom.Imaging.Types;

{ TEngineGlRendererWipe }

class function TEngineGlRendererWipe.PowerOfTwo(const AValue: Integer): Integer;
begin
  Result := 1;
  while Result < AValue do
    Result := Result * 2;
end;

procedure TEngineGlRendererWipe.ReadScreen(const ADestination: PLongWordArray);
begin
  TGlMainRoutines.I_ReadScreen32(ADestination);
  TGlMainRoutines.I_ReverseScreen(ADestination);
end;

procedure TEngineGlRendererWipe.StartMelt(const AMelt: IImagingMeltWipe; const AStart, AEnd: PLongWordArray);
var
  LSettings: TImagingWipeSettings;
begin
  LSettings.Width := TGameDefState.SCREENWIDTH;
  LSettings.Height := TGameDefState.SCREENHEIGHT;
  // the buffer of the wipe is f_wipe's: TEngineGlFrameEnder and wipe_ClearMemory read it there
  TWipeScreenData.WIPESCREENWIDTH := PowerOfTwo(TGameDefState.SCREENWIDTH);
  TWipeScreenData.WIPESCREENHEIGHT := PowerOfTwo(TGameDefState.SCREENHEIGHT);
  if not Assigned(TWipeScreenData.w_screen32) then
    TWipeScreenData.w_screen32 := TDelphiRoutines.malloc(
      TWipeScreenData.WIPESCREENWIDTH * TWipeScreenData.WIPESCREENHEIGHT * SizeOf(Cardinal));
  LSettings.DestinationPitch := TWipeScreenData.WIPESCREENWIDTH;
  LSettings.AlphaMask := $FF000000;
  AMelt.StartOnBuffers(LSettings, @AStart[0], @AEnd[0], @TWipeScreenData.w_screen32[0]);
end;

function TEngineGlRendererWipe.RunsCustomWipe: Boolean;
begin
  Result := False;
end;

end.
