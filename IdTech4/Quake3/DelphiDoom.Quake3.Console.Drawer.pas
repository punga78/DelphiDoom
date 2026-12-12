{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the drawing of the client console          }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software):                }
{  Con_DrawSolidConsole, Con_DrawInput (cl_console.c), SCR_DrawSmallChar.     }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the    }
{  Quake III Arena source code and is therefore available under the GNU       }
{  General Public License, version 2 or (at your option) any later version.   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Console.Drawer;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Quake3.Console.Intf;

type
  /// <summary>
  ///   The open console over the upper half of the screen of 640x480: its background, the red line under it and the
  ///   line being typed with the characters of the game and the blinking cursor. No printed text, no scrolling, no
  ///   animation
  /// </summary>
  TQ3ConsoleDrawer = class(TInterfacedObject, IQ3ConsoleOverlay)
  strict private
    FLine: IQ3ConsoleLine;
    FCanvas: IQ3ConsoleCanvas;
    FMilliseconds: TFunc<Integer>;
    procedure DrawBackground;
    procedure DrawChar(AX, AY: Integer; AChar: Byte; AShader: Integer);
    procedure DrawInput;
  public
    /// <summary>AMilliseconds drives the blink of the cursor. EArgumentNilException if one is missing</summary>
    constructor Create(const ALine: IQ3ConsoleLine; const ACanvas: IQ3ConsoleCanvas;
      const AMilliseconds: TFunc<Integer>);
    /// <inheritdoc/>
    procedure Draw;
  end;

implementation

const
  SCREEN_WIDTH = 640;
  // half of the 480 lines (con.finalFrac), less the red line of 2
  LINE_Y = 238;
  LINE_HEIGHT = 2;
  SMALLCHAR_WIDTH = 8;
  SMALLCHAR_HEIGHT = 16;
  // vislines - 2 * SMALLCHAR_HEIGHT
  INPUT_Y = 208;
  // the blocks of 10 of the font: the cursor of the insert mode
  CURSOR_CHAR = 10;
  CHARSET_CELL = 1 / 16;

{ TQ3ConsoleDrawer }

constructor TQ3ConsoleDrawer.Create(const ALine: IQ3ConsoleLine; const ACanvas: IQ3ConsoleCanvas;
  const AMilliseconds: TFunc<Integer>);
begin
  inherited Create;
  if not Assigned(ALine) then
    raise EArgumentNilException.Create('ALine');
  if not Assigned(ACanvas) then
    raise EArgumentNilException.Create('ACanvas');
  if not Assigned(AMilliseconds) then
    raise EArgumentNilException.Create('AMilliseconds');
  FLine := ALine;
  FCanvas := ACanvas;
  FMilliseconds := AMilliseconds;
end;

procedure TQ3ConsoleDrawer.DrawBackground;
var
  LConsole: Integer;
  LWhite: Integer;
begin
  LConsole := FCanvas.RegisterShader('console');
  LWhite := FCanvas.RegisterShader('white');
  if LConsole <> 0 then
  begin
    FCanvas.SetColor(1, 1, 1, 1);
    FCanvas.DrawStretchPic(0, 0, SCREEN_WIDTH, LINE_Y, 0, 0, 1, 1, LConsole);
  end
  else
  begin
    // a game without the shader of the console: a dark box
    FCanvas.SetColor(0.1, 0.1, 0.1, 1);
    FCanvas.DrawStretchPic(0, 0, SCREEN_WIDTH, LINE_Y, 0, 0, 0, 0, LWhite);
  end;
  FCanvas.SetColor(1, 0, 0, 1);
  FCanvas.DrawStretchPic(0, LINE_Y, SCREEN_WIDTH, LINE_HEIGHT, 0, 0, 0, 0, LWhite);
end;

procedure TQ3ConsoleDrawer.DrawChar(AX, AY: Integer; AChar: Byte; AShader: Integer);
var
  LS: Single;
  LT: Single;
begin
  if AChar = Ord(' ') then
    Exit;
  LS := (AChar and 15) * CHARSET_CELL;
  LT := (AChar shr 4) * CHARSET_CELL;
  FCanvas.DrawStretchPic(AX, AY, SMALLCHAR_WIDTH, SMALLCHAR_HEIGHT, LS, LT, LS + CHARSET_CELL, LT + CHARSET_CELL,
    AShader);
end;

procedure TQ3ConsoleDrawer.DrawInput;
var
  LChars: Integer;
  LText: AnsiString;
  LColumn: Integer;
  LIndex: Integer;
begin
  LChars := FCanvas.RegisterShader('gfx/2d/bigchars');
  FCanvas.SetColor(1, 1, 1, 1);
  DrawChar(SMALLCHAR_WIDTH, INPUT_Y, Ord(']'), LChars);
  LText := FLine.VisibleText(LColumn);
  for LIndex := 1 to Length(LText) do
    DrawChar((LIndex + 1) * SMALLCHAR_WIDTH, INPUT_Y, Ord(LText[LIndex]), LChars);
  // cls.realtime >> 8: on and off every 256 ms
  if (FMilliseconds() shr 8) and 1 = 0 then
    DrawChar((LColumn + 2) * SMALLCHAR_WIDTH, INPUT_Y, CURSOR_CHAR, LChars);
end;

procedure TQ3ConsoleDrawer.Draw;
begin
  if not FLine.IsOpen then
    Exit;
  DrawBackground;
  DrawInput;
  // re.SetColor( NULL )
  FCanvas.SetColor(1, 1, 1, 1);
end;

end.
