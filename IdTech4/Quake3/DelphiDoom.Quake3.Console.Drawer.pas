{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the drawing of the client console          }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software):                }
{  Con_DrawSolidConsole, Con_DrawNotify, Con_DrawInput (cl_console.c),        }
{  SCR_DrawSmallChar, g_color_table (q_math.c).                               }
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
  ///   The open console over the upper half of the screen of 640x480: its background, the red line under it, the
  ///   last printed lines and the line being typed with the characters of the game and the blinking cursor. With the
  ///   console up, the notify lines at the top of the screen. A view scrolled back has a row of red "^" under the
  ///   text. No animation, no version text
  /// </summary>
  TQ3ConsoleDrawer = class(TInterfacedObject, IQ3ConsoleOverlay)
  strict private
    FLine: IQ3ConsoleLine;
    FCanvas: IQ3ConsoleCanvas;
    FLines: IQ3ConsoleLines;
    FNotifySeconds: TFunc<Single>;
    FMilliseconds: TFunc<Integer>;
    procedure DrawBackground;
    procedure DrawChar(AX, AY: Integer; AChar: Byte; AShader: Integer);
    procedure DrawCells(const ACells: TQ3ConsoleCells; AY: Integer; var AColor: Integer; AShader: Integer);
    procedure DrawText;
    procedure DrawBackArrows(AShader: Integer);
    procedure DrawInput;
    procedure DrawNotify;
    procedure SetTextColor(AColor: Integer);
  public
    /// <summary>
    ///   AMilliseconds drives the blink of the cursor, ANotifySeconds is con_notifytime. EArgumentNilException if
    ///   one is missing
    /// </summary>
    constructor Create(const ALine: IQ3ConsoleLine; const ACanvas: IQ3ConsoleCanvas; const ALines: IQ3ConsoleLines;
      const AMilliseconds: TFunc<Integer>; const ANotifySeconds: TFunc<Single>);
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
  // lines - 3 * SMALLCHAR_HEIGHT: the last printed line of the open console
  TEXT_Y = 192;
  COLOR_WHITE = 7;
  COLOR_RED = 1;
  // con.linewidth, and an arrow every ARROW_STEP columns
  CONSOLE_COLUMNS = 78;
  ARROW_STEP = 4;
  // g_color_table: black, red, green, yellow, blue, cyan, magenta, white
  COLOR_TABLE: array[0..COLOR_WHITE, 0..2] of Byte = (
    (0, 0, 0), (1, 0, 0), (0, 1, 0), (1, 1, 0), (0, 0, 1), (0, 1, 1), (1, 0, 1), (1, 1, 1));

{ TQ3ConsoleDrawer }

constructor TQ3ConsoleDrawer.Create(const ALine: IQ3ConsoleLine; const ACanvas: IQ3ConsoleCanvas;
  const ALines: IQ3ConsoleLines; const AMilliseconds: TFunc<Integer>; const ANotifySeconds: TFunc<Single>);
begin
  inherited Create;
  if not Assigned(ALine) then
    raise EArgumentNilException.Create('ALine');
  if not Assigned(ACanvas) then
    raise EArgumentNilException.Create('ACanvas');
  if not Assigned(ALines) then
    raise EArgumentNilException.Create('ALines');
  if not Assigned(AMilliseconds) then
    raise EArgumentNilException.Create('AMilliseconds');
  if not Assigned(ANotifySeconds) then
    raise EArgumentNilException.Create('ANotifySeconds');
  FLines := ALines;
  FNotifySeconds := ANotifySeconds;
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

procedure TQ3ConsoleDrawer.SetTextColor(AColor: Integer);
begin
  FCanvas.SetColor(COLOR_TABLE[AColor, 0], COLOR_TABLE[AColor, 1], COLOR_TABLE[AColor, 2], 1);
end;

// the color is set only when it changes, also across the lines
procedure TQ3ConsoleDrawer.DrawCells(const ACells: TQ3ConsoleCells; AY: Integer; var AColor: Integer;
  AShader: Integer);
var
  LColumn: Integer;
  LChar: Byte;
  LColor: Integer;
begin
  for LColumn := 0 to High(ACells) do
  begin
    LChar := ACells[LColumn] and $FF;
    if LChar = Ord(' ') then
      Continue;
    LColor := (ACells[LColumn] shr 8) and COLOR_WHITE;
    if LColor <> AColor then
    begin
      AColor := LColor;
      SetTextColor(AColor);
    end;
    DrawChar((LColumn + 1) * SMALLCHAR_WIDTH, AY, LChar, AShader);
  end;
end;

// the view is scrolled back: there is more below
procedure TQ3ConsoleDrawer.DrawBackArrows(AShader: Integer);
var
  LColumn: Integer;
begin
  SetTextColor(COLOR_RED);
  LColumn := 0;
  while LColumn < CONSOLE_COLUMNS do
  begin
    DrawChar((LColumn + 1) * SMALLCHAR_WIDTH, TEXT_Y, Ord('^'), AShader);
    Inc(LColumn, ARROW_STEP);
  end;
end;

// from the bottom up, until the top of the screen or the start of the text
procedure TQ3ConsoleDrawer.DrawText;
var
  LChars: Integer;
  LCells: TQ3ConsoleCells;
  LRow: Integer;
  LColor: Integer;
  LBottom: Integer;
begin
  LChars := FCanvas.RegisterShader('gfx/2d/bigchars');
  LBottom := TEXT_Y;
  if FLines.IsScrolledBack then
  begin
    DrawBackArrows(LChars);
    Dec(LBottom, SMALLCHAR_HEIGHT);
  end;
  LColor := COLOR_WHITE;
  SetTextColor(LColor);
  LRow := 0;
  while (LBottom - LRow * SMALLCHAR_HEIGHT >= 0) and FLines.LineFromBottom(LRow, LCells) do
  begin
    DrawCells(LCells, LBottom - LRow * SMALLCHAR_HEIGHT, LColor, LChars);
    Inc(LRow);
  end;
end;

// Con_DrawNotify: an empty line takes its place too
procedure TQ3ConsoleDrawer.DrawNotify;
var
  LChars: Integer;
  LLines: TArray<TQ3ConsoleCells>;
  LIndex: Integer;
  LColor: Integer;
begin
  LLines := FLines.NotifyLines(FNotifySeconds() * 1000);
  if Length(LLines) = 0 then
    Exit;
  LChars := FCanvas.RegisterShader('gfx/2d/bigchars');
  LColor := COLOR_WHITE;
  SetTextColor(LColor);
  for LIndex := 0 to High(LLines) do
    DrawCells(LLines[LIndex], LIndex * SMALLCHAR_HEIGHT, LColor, LChars);
  // re.SetColor( NULL )
  SetTextColor(COLOR_WHITE);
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
  begin
    DrawNotify;
    Exit;
  end;
  DrawBackground;
  DrawText;
  DrawInput;
  // re.SetColor( NULL )
  FCanvas.SetColor(1, 1, 1, 1);
end;

end.
