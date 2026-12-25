{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the video, the lumps and the font of the overlay       }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  The only class that reads the video buffers, the palette, the lumps, the    }
{  font and the level time for the overlay drawer of the scripts, and that    }
{  puts the overlay over a frame (with the threads of the engine).             }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Script.Overlay.Canvas;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Renderer.Surface.Intf,
  DelphiDoom.ScriptHost.Overlay.Intf,
  DelphiDoom.ScriptHost.Overlay.Types;

type
  /// <summary>
  ///   The overlay canvas of the game: v_video, w_wad, hu_stuff, the level time and the surface of
  ///   the renderer (8 or 32 bit screen)
  /// </summary>
  TEngineOverlayCanvas = class(TInterfacedObject, IOverlayCanvas)
  strict private
    const
      SSurfaceMissing = 'The surface of the renderer of the overlay canvas is nil';
  strict private
    FSurface: IEngineRendererSurface;
  public
    /// <summary>
    ///   Receives the surface of the renderer of the program, that says if the overlay goes to the 8
    ///   or to the 32 bit screen. Raises EArgumentNilException when ASurface is nil.
    /// </summary>
    constructor Create(const ASurface: IEngineRendererSurface);
    /// <summary>
    ///   Returns the width in pixels of the foreground screen (SCN_FG) as given by V_GetScreenWidth.
    /// </summary>
    function ScreenWidth: Integer;
    /// <summary>
    ///   Returns the height in pixels of the foreground screen (SCN_FG) as given by V_GetScreenHeight.
    /// </summary>
    function ScreenHeight: Integer;
    /// <summary>
    ///   Returns the level time in tics (TTickState.LevelTime) for overlay scripts.
    /// </summary>
    function LevelTime: Integer;
    /// <summary>
    ///   Returns the palette index closest to the RGB color (ARed, AGreen, ABlue) in the current video palette
    ///   (V_FindAproxColorIndex).
    /// </summary>
    function FindColorIndex(const ARed, AGreen, ABlue: Byte): Byte;
    /// <summary>
    ///   Returns the lump number of the patch or sprite named AName, or a negative value if there is none
    ///   (W_CheckNumForName restricted to TYPE_PATCH or TYPE_SPRITE).
    /// </summary>
    function FindPatchLump(const AName: string): Integer;
    /// <summary>
    ///   Loads the lump ALump into the zone with the PU_STATIC tag and returns the pointer, so it stays resident
    ///   until freed.
    /// </summary>
    function CachePatch(const ALump: Integer): Pointer;
    /// <summary>
    ///   Returns the HUD font patch for AChar when it lies in the font range of the game (HU_FONTSTART up to
    ///   HU_FONTEND in Doom and Strife, HU_CFONTEND in Heretic and Hexen), otherwise nil.
    /// </summary>
    function FontPatch(const AChar: Char): Pointer;
    /// <summary>
    ///   Returns the firstinterpolation flag of the net loop: True for the first interpolated frame of a game tic.
    /// </summary>
    function IsFirstInterpolation: Boolean;
    /// <summary>
    ///   Writes AText to the engine warning log (I_Warning).
    /// </summary>
    procedure Warning(const AText: string);
    /// <summary>
    ///   Sets needsbackscreen so the renderer redraws the background behind the view on the next frame.
    /// </summary>
    procedure MarkScreenDirty;
    /// <summary>
    ///   Copies the overlay in AData onto the frame: for each overlay pixel that is not 0 it writes the palette index
    ///   (8 bit screen) or the videopal color (32 bit screen), as the surface of the renderer says. Large areas are
    ///   split across worker threads when multithreading is on.
    /// </summary>
    procedure Flash(const AData: TOverlayFlashData);
  end;

implementation

uses
  System.SysUtils,
  d_net,
  hu_stuff,
  i_system,
  i_threads,
  mt_utils,
  p_tick,
  r_defs,
  v_data,
  v_video,
  w_wad,
  z_zone;

type
  /// <summary>The part of the overlay that a thread flashes: the pixels from Start to Finish</summary>
  TOverlayFlashPart = record
    Data: POverlayFlashData;
    Start: Integer;
    Finish: Integer;
  end;
  POverlayFlashPart = ^TOverlayFlashPart;

// the 8 bit screen: the pixels of the overlay that are not 0 replace those of the frame (never in
// OpenGL, whose surface is always 32 bit)
function OverlayFlashThread8(AParameter: Pointer): Integer; stdcall;
var
  LAParameters: POverlayFlashPart;
  LDestination: PByte;
  LSource: PByte;
  LStart, LFinish: Integer;
  LValue: Byte;
  LLookup: POverlayLookup;
begin
  Result := 0;
  LAParameters := AParameter;
  // read once: the loop runs for every pixel of the screen that the overlay covers
  LLookup := LAParameters.Data.Lookup;

  LStart := LAParameters.Data.FirstLookup[LAParameters.Start];
  LDestination := @TVideoDataRoutines.screens[SCN_FG][LStart];

  LFinish := LAParameters.Data.LastLookup[LAParameters.Finish];

  repeat
    LSource := LLookup[LStart];
    if PCardinal(LSource)^ = 0 then
    begin
      Inc(LStart, 4);
      Inc(LDestination, 4);
    end
    else
    begin
      LValue := LSource^;
      if LValue <> 0 then
        LDestination^ := LValue;
      Inc(LStart);
      Inc(LDestination);
    end;
  until LStart > LFinish;
end;

// the 32 bit screen: the colors of the palette for the pixels of the overlay that are not 0
function OverlayFlashThread32(AParameter: Pointer): Integer; stdcall;
var
  LAParameters: POverlayFlashPart;
  LDestination: PCardinal;
  LSource: PByte;
  LStart, LFinish: Integer;
  LValue: Byte;
  LLookup: POverlayLookup;
begin
  Result := 0;
  LAParameters := AParameter;
  // read once: the loop runs for every pixel of the screen that the overlay covers
  LLookup := LAParameters.Data.Lookup;

  LStart := LAParameters.Data.FirstLookup[LAParameters.Start];
  LDestination := @TVideoDataRoutines.screen32[LStart];

  LFinish := LAParameters.Data.LastLookup[LAParameters.Finish];

  repeat
    LSource := LLookup[LStart];
    if PCardinal(LSource)^ = 0 then
    begin
      Inc(LStart, 4);
      Inc(LDestination, 4);
    end
    else
    begin
      LValue := LSource^;
      if LValue <> 0 then
        LDestination^ := videopal[LValue];
      Inc(LStart);
      Inc(LDestination);
    end;
  until LStart > LFinish;
end;

type
  /// <summary>The helpers of this unit, as static methods (issue #266)</summary>
  TEngineOverlayFlashLocalRoutines = class sealed
  public
    class procedure FlashParts(const AData: TOverlayFlashData; const AThread: threadfunc_t); static;
  end;

// the overlay is flashed by the threads of the engine when it covers more than 8 rows of 320 pixels
class procedure TEngineOverlayFlashLocalRoutines.FlashParts(const AData: TOverlayFlashData; const AThread: threadfunc_t);
var
  LParts: array[0..16] of TOverlayFlashPart;
  LThread: threadfunc_t;
  LIndex: Integer;
  LThreads: Integer;
  LSize: Integer;
begin
  LThread := AThread;
  LSize := AData.Finish - AData.Start;
  if TSystemRoutines.usemultithread and (LSize > 8 * 320) then
  begin
    LThreads := TSystemRoutines.I_GetNumCPUs;
    if LThreads < 2 then
      LThreads := 2
    else if LThreads > 17 then
      LThreads := 17;
    LSize := LSize div LThreads;
    LParts[0].Data := @AData;
    LParts[0].Start := AData.Start;
    for LIndex := 1 to LThreads - 1 do
    begin
      LParts[LIndex].Data := @AData;
      LParts[LIndex - 1].Finish := AData.Start + LSize * LIndex;
      LParts[LIndex].Start := LParts[LIndex - 1].Finish + 1;
    end;
    LParts[LThreads - 1].Finish := AData.Finish;
    case LThreads of
      2:
        TWorkerRoutines.MT_Execute(
          LThread, @LParts[0],
          LThread, @LParts[1]
        );
      3:
        TWorkerRoutines.MT_Execute(
          LThread, @LParts[0],
          LThread, @LParts[1],
          LThread, @LParts[2]
        );
      4:
        TWorkerRoutines.MT_Execute4(
          LThread, @LParts[0],
          LThread, @LParts[1],
          LThread, @LParts[2],
          LThread, @LParts[3]
        );
      5:
        TWorkerRoutines.MT_Execute(
          LThread, @LParts[0],
          LThread, @LParts[1],
          LThread, @LParts[2],
          LThread, @LParts[3],
          LThread, @LParts[4]
        );
      6:
        TWorkerRoutines.MT_Execute6(
         LThread, @LParts[0],
         LThread, @LParts[1],
         LThread, @LParts[2],
         LThread, @LParts[3],
         LThread, @LParts[4],
         LThread, @LParts[5]
        );
      7:
        TWorkerRoutines.MT_Execute(
         LThread, @LParts[0],
         LThread, @LParts[1],
         LThread, @LParts[2],
         LThread, @LParts[3],
         LThread, @LParts[4],
         LThread, @LParts[5],
         LThread, @LParts[6]
        );
      8:
        TWorkerRoutines.MT_Execute8(
         LThread, @LParts[0],
         LThread, @LParts[1],
         LThread, @LParts[2],
         LThread, @LParts[3],
         LThread, @LParts[4],
         LThread, @LParts[5],
         LThread, @LParts[6],
         LThread, @LParts[7]
        );
      9:
        TWorkerRoutines.MT_Execute(
         LThread, @LParts[0],
         LThread, @LParts[1],
         LThread, @LParts[2],
         LThread, @LParts[3],
         LThread, @LParts[4],
         LThread, @LParts[5],
         LThread, @LParts[6],
         LThread, @LParts[7],
         LThread, @LParts[8]
        );
     10:
        TWorkerRoutines.MT_Execute(
         LThread, @LParts[0],
         LThread, @LParts[1],
         LThread, @LParts[2],
         LThread, @LParts[3],
         LThread, @LParts[4],
         LThread, @LParts[5],
         LThread, @LParts[6],
         LThread, @LParts[7],
         LThread, @LParts[8],
         LThread, @LParts[9]
        );
     11:
        TWorkerRoutines.MT_Execute(
         LThread, @LParts[0],
         LThread, @LParts[1],
         LThread, @LParts[2],
         LThread, @LParts[3],
         LThread, @LParts[4],
         LThread, @LParts[5],
         LThread, @LParts[6],
         LThread, @LParts[7],
         LThread, @LParts[8],
         LThread, @LParts[9],
         LThread, @LParts[10]
        );
     12:
        TWorkerRoutines.MT_Execute12(
         LThread, @LParts[0],
         LThread, @LParts[1],
         LThread, @LParts[2],
         LThread, @LParts[3],
         LThread, @LParts[4],
         LThread, @LParts[5],
         LThread, @LParts[6],
         LThread, @LParts[7],
         LThread, @LParts[8],
         LThread, @LParts[9],
         LThread, @LParts[10],
         LThread, @LParts[11]
        );
     13:
        TWorkerRoutines.MT_Execute(
         LThread, @LParts[0],
         LThread, @LParts[1],
         LThread, @LParts[2],
         LThread, @LParts[3],
         LThread, @LParts[4],
         LThread, @LParts[5],
         LThread, @LParts[6],
         LThread, @LParts[7],
         LThread, @LParts[8],
         LThread, @LParts[9],
         LThread, @LParts[10],
         LThread, @LParts[11],
         LThread, @LParts[12]
        );
     14:
        TWorkerRoutines.MT_Execute(
         LThread, @LParts[0],
         LThread, @LParts[1],
         LThread, @LParts[2],
         LThread, @LParts[3],
         LThread, @LParts[4],
         LThread, @LParts[5],
         LThread, @LParts[6],
         LThread, @LParts[7],
         LThread, @LParts[8],
         LThread, @LParts[9],
         LThread, @LParts[10],
         LThread, @LParts[11],
         LThread, @LParts[12],
         LThread, @LParts[13]
        );
     15:
        TWorkerRoutines.MT_Execute(
         LThread, @LParts[0],
         LThread, @LParts[1],
         LThread, @LParts[2],
         LThread, @LParts[3],
         LThread, @LParts[4],
         LThread, @LParts[5],
         LThread, @LParts[6],
         LThread, @LParts[7],
         LThread, @LParts[8],
         LThread, @LParts[9],
         LThread, @LParts[10],
         LThread, @LParts[11],
         LThread, @LParts[12],
         LThread, @LParts[13],
         LThread, @LParts[14]
        );
     16:
        TWorkerRoutines.MT_Execute16(
         LThread, @LParts[0],
         LThread, @LParts[1],
         LThread, @LParts[2],
         LThread, @LParts[3],
         LThread, @LParts[4],
         LThread, @LParts[5],
         LThread, @LParts[6],
         LThread, @LParts[7],
         LThread, @LParts[8],
         LThread, @LParts[9],
         LThread, @LParts[10],
         LThread, @LParts[11],
         LThread, @LParts[12],
         LThread, @LParts[13],
         LThread, @LParts[14],
         LThread, @LParts[15]
        );
      else
        TWorkerRoutines.MT_Execute(
         LThread, @LParts[0],
         LThread, @LParts[1],
         LThread, @LParts[2],
         LThread, @LParts[3],
         LThread, @LParts[4],
         LThread, @LParts[5],
         LThread, @LParts[6],
         LThread, @LParts[7],
         LThread, @LParts[8],
         LThread, @LParts[9],
         LThread, @LParts[10],
         LThread, @LParts[11],
         LThread, @LParts[12],
         LThread, @LParts[13],
         LThread, @LParts[14],
         LThread, @LParts[15],
         LThread, @LParts[16]
        );
    end;
  end
  else
  begin
    LParts[0].Data := @AData;
    LParts[0].Start := AData.Start;
    LParts[0].Finish := AData.Finish;
    LThread(@LParts[0]);
  end;
end;

{ TEngineOverlayCanvas }

constructor TEngineOverlayCanvas.Create(const ASurface: IEngineRendererSurface);
begin
  inherited Create;
  if not Assigned(ASurface) then
    raise EArgumentNilException.Create(SSurfaceMissing);
  FSurface := ASurface;
end;

function TEngineOverlayCanvas.ScreenWidth: Integer;
begin
  Result := TVideoRoutines.V_GetScreenWidth(SCN_FG);
end;

function TEngineOverlayCanvas.ScreenHeight: Integer;
begin
  Result := TVideoRoutines.V_GetScreenHeight(SCN_FG);
end;

function TEngineOverlayCanvas.LevelTime: Integer;
begin
  // qualified: a method with the name of a global hides the global
  Result := TTickState.LevelTime;
end;

function TEngineOverlayCanvas.FindColorIndex(const ARed, AGreen, ABlue: Byte): Byte;
begin
  Result := Byte(TVideoRoutines.V_FindAproxColorIndex(@videopal,
    Cardinal(ABlue) or (Cardinal(AGreen) shl 8) or (Cardinal(ARed) shl 16)));
end;

function TEngineOverlayCanvas.FindPatchLump(const AName: string): Integer;
begin
  Result := TWadRoutines.W_CheckNumForName(AName, TYPE_PATCH or TYPE_SPRITE);
end;

function TEngineOverlayCanvas.CachePatch(const ALump: Integer): Pointer;
begin
  Result := TWadRoutines.W_CacheLumpNum(ALump, PU_STATIC);
end;

function TEngineOverlayCanvas.FontPatch(const AChar: Char): Pointer;
begin
  if (AChar >= HU_FONTSTART) and
     (AChar <=
{$IFDEF DOOM_OR_STRIFE}HU_FONTEND
{$ELSE}HU_CFONTEND
{$ENDIF}) then
    Result :=
{$IFDEF DOOM_OR_STRIFE}THudRoutines.hu_font
{$ELSE}THudRoutines.hu_font3
{$ENDIF}[Ord(AChar) - Ord(HU_FONTSTART)]
  else
    Result := nil;
end;

function TEngineOverlayCanvas.IsFirstInterpolation: Boolean;
begin
  Result := TNetLoopState.firstinterpolation;
end;

procedure TEngineOverlayCanvas.Warning(const AText: string);
begin
  I_Warning(AText);
end;

procedure TEngineOverlayCanvas.MarkScreenDirty;
begin
  TRendererDefsState.needsbackscreen := True;
end;

procedure TEngineOverlayCanvas.Flash(const AData: TOverlayFlashData);
begin
  if FSurface.DrawsTrueColor then
    TEngineOverlayFlashLocalRoutines.FlashParts(AData, @OverlayFlashThread32)
  else
    TEngineOverlayFlashLocalRoutines.FlashParts(AData, @OverlayFlashThread8);
end;

end.
