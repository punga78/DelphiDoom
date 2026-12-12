{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the contracts of the client console        }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software):                }
{  Con_ToggleConsole_f, Con_DrawInput (cl_console.c).                         }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the    }
{  Quake III Arena source code and is therefore available under the GNU       }
{  General Public License, version 2 or (at your option) any later version.   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Console.Intf;
{$I DelphiDoom.Quake3.inc}

interface

type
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
    /// <summary>Draws; nothing while the console is up</summary>
    procedure Draw;
  end;

implementation

end.
