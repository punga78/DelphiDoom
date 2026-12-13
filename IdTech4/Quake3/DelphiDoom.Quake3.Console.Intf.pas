{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the contracts of the client console        }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software):                }
{  Con_ToggleConsole_f, Con_DrawInput (cl_console.c), field_t (qcommon.h).    }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the    }
{  Quake III Arena source code and is therefore available under the GNU       }
{  General Public License, version 2 or (at your option) any later version.   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Console.Intf;
{$I DelphiDoom.Quake3.inc}

interface

const
  /// <summary>The scan code win_wndproc.c maps to the console key: it does not depend on the layout</summary>
  Q3_SCAN_CONSOLE = $29;

type
  /// <summary>A line of the console: a cell has the color (0..7) in the high byte and the character in the low one</summary>
  TQ3ConsoleCells = TArray<Word>;

  /// <summary>field_t: a typed line with the place of its cursor and of the first column shown</summary>
  TQ3ConsoleFieldState = record
    Text: AnsiString;
    Cursor: Integer;
    Scroll: Integer;
  end;

  /// <summary>The Tab key of the console</summary>
  // stile-ok: S05 contratti della console
  IQ3ConsoleCompleter = interface
    ['{3D7F1A64-8C29-4E5B-B07A-96D2C4E18F53}']
    /// <summary>Field_CompleteCommand: the text and the cursor of the line change, the first column shown stays
    /// </summary>
    procedure Complete(var AState: TQ3ConsoleFieldState);
  end;

  /// <summary>Com_Printf towards the console of the window: the text with its color codes</summary>
  // stile-ok: S05 contratti della console
  IQ3ConsoleTranscript = interface
    ['{4F8A2D17-9B63-4C05-A1E8-7D24C9B0F356}']
    /// <summary>CL_ConsolePrint</summary>
    procedure Print(const AText: AnsiString);
  end;

  /// <summary>The printed lines shown for a short time while the console is up</summary>
  // stile-ok: S05 contratti della console
  IQ3ConsoleNotify = interface
    ['{91C3E7B4-2A58-4D6F-8E10-5B7F3A92C4D1}']
    /// <summary>Con_ClearNotify: what was printed until now is not a notify line any more</summary>
    procedure ClearNotify;
  end;

  /// <summary>What the drawing of the console reads of the printed text</summary>
  // stile-ok: S05 contratti della console
  IQ3ConsoleLines = interface(IQ3ConsoleNotify)
    ['{C6E90B25-7F14-4A8B-B3D2-18A5E0D74F6C}']
    /// <summary>The line ARow lines above the bottom of the view (0: the lowest); False when there are no more.
    /// The view follows the last line written unless the player scrolled back</summary>
    function LineFromBottom(ARow: Integer; out ACells: TQ3ConsoleCells): Boolean;
    /// <summary>The notify lines not older than ADurationMilliseconds, the oldest first</summary>
    function NotifyLines(ADurationMilliseconds: Single): TArray<TQ3ConsoleCells>;
    /// <summary>The bottom of the view is not the last line written (con.display <> con.current)</summary>
    function IsScrolledBack: Boolean;
  end;

  /// <summary>The keys that move the view over the printed text</summary>
  // stile-ok: S05 contratti della console
  IQ3ConsoleScrolling = interface
    ['{5E13C8A0-4D72-49B6-9A2F-71C0E6B8D345}']
    /// <summary>Con_PageUp: two lines back, not past the start of the ring</summary>
    procedure PageUp;
    /// <summary>Con_PageDown: two lines on, not past the last one</summary>
    procedure PageDown;
    /// <summary>Con_Top</summary>
    procedure ScrollTop;
    /// <summary>Con_Bottom</summary>
    procedure ScrollBottom;
  end;

  /// <summary>Whether the console of the client is down (KEYCATCH_CONSOLE)</summary>
  IQ3ConsoleState = interface
    ['{7A1D4C92-3E58-4B07-9F6A-C2D85B14E3A0}']
    /// <summary>The console takes the keys and the mouse does not move the player</summary>
    function IsOpen: Boolean;
  end;

  /// <summary>The line the player is typing in the console</summary>
  // stile-ok: S05 contratti della console
  IQ3ConsoleLine = interface(IQ3ConsoleState)
    ['{B5E02F67-84AC-4D19-A3C1-6F970D2E58B4}']
    /// <summary>The part of the line that fits in the console and the column of the cursor in it</summary>
    function VisibleText(out ACursorColumn: Integer): AnsiString;
  end;

  /// <summary>Whether the chat line is up (KEYCATCH_MESSAGE)</summary>
  // stile-ok: S05 contratti della console
  IQ3ChatState = interface
    ['{8E3A5C17-42D9-4B6F-A0E8-3C71D2F95B84}']
    /// <summary>The chat takes the keys; the mouse still moves the player</summary>
    function IsActive: Boolean;
  end;

  /// <summary>The chat line the player is typing in the game</summary>
  // stile-ok: S05 contratti della console
  IQ3ChatLine = interface(IQ3ChatState)
    ['{F4B90D62-1A7C-4E35-9C48-B6052E8AD137}']
    /// <summary>The line goes to the team (messagemode2)</summary>
    function IsTeam: Boolean;
    /// <summary>The part of the line that fits and the column of the cursor in it</summary>
    function VisibleText(out ACursorColumn: Integer): AnsiString;
  end;

  /// <summary>Where the console is drawn: the 2D of the renderer on a screen of 640x480</summary>
  // stile-ok: S05 contratti della console
  IQ3ConsoleCanvas = interface
    ['{2C9F81D4-6B30-4E75-8A52-E14D07B3C96F}']
    /// <summary>re.RegisterShader: 0 for a shader that cannot be used</summary>
    function RegisterShader(const AName: AnsiString): Integer;
    /// <summary>re.SetColor</summary>
    procedure SetColor(ARed, AGreen, ABlue, AAlpha: Single);
    /// <summary>re.DrawStretchPic</summary>
    procedure DrawStretchPic(AX, AY, AWidth, AHeight, AS1, AT1, AS2, AT2: Single; AShader: Integer);
  end;

  /// <summary>What is drawn over the picture of cgame, inside the same frame</summary>
  // stile-ok: S05 contratti della console
  IQ3ConsoleOverlay = interface
    ['{D84B36A1-9C02-47FE-B5E8-03A7C1F6924D}']
    /// <summary>The open console, or the notify lines while the console is up</summary>
    procedure Draw;
  end;

implementation

end.
