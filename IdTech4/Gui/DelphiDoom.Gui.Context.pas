{******************************************************************************}
{                                                                              }
{  DelphiDoom: gui library - TGuiContext, what the windows of a gui share      }
{                                                                              }
{  Port of the GUI of Doom 3 (id Software, GPL v3): ui\UserInterfaceLocal.h    }
{  (the state of idUserInterfaceLocal that idWindow reads through              }
{  <c>gui->...</c>) and the statics of idWindow::EvalRegs.                     }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Gui.Context;

interface

uses
  DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Scanner.IdDict, DelphiDoom.Gui.Regs.Types, DelphiDoom.Gui.Regs.Intf,
  DelphiDoom.Gui.Window.Intf, DelphiDoom.Gui.Cvars.Intf, DelphiDoom.Gui.Material.Intf, DelphiDoom.Gui.DrawContext,
  DelphiDoom.Gui.Window.Keys, DelphiDoom.Gui.Window.Hosts, System.SysUtils;

type
  /// <summary>
  ///   The state that the windows of one gui share: the time, the dictionary of the gui variables
  ///   (<c>gui::name</c>), the desktop, the commands to hand to the game, and the services (all optional)
  ///   the original takes from globals. It also holds the register array of <c>EvalRegs</c>, a static of the
  ///   original, and the window that evaluated last.
  /// </summary>
  TGuiContext = class
  strict private
    FStateDict: TIdDict;
    FLog: IIdLibLog;
  public
    Time: Integer;
    SourceFile: AnsiString;
    Active: Boolean;
    PendingCommand: AnsiString;
    Desktop: IGuiWindowNode;
    GameHost: IGuiGameHost;
    Language: IGuiLanguage;
    Tables: IGuiTables;
    Fonts: IGuiFontLookup;
    /// <summary>The device context the windows draw with (not owned); nil: nothing is drawn</summary>
    DrawContext: TGuiDrawContext;
    Materials: IGuiMaterialLookup;
    Cvars: IGuiCvars;
    /// <summary>idKeyInput::IsDown (shift and control); nil: no key is down</summary>
    Keys: IGuiKeyState;
    KeyBindings: IGuiKeyBindings;
    FileLister: IGuiFileLister;
    ScratchImages: IGuiScratchImages;
    RenderHost: IGuiRenderHost;
    /// <summary>The command the last HandleEvent returned (idUserInterfaceLocal::GetReturnCmd)</summary>
    ReturnCommand: AnsiString;
    /// <summary>The statics actionDownRun and actionUpRun of idWindow::HandleEvent</summary>
    ActionDownRun: Boolean;
    /// <summary>The window that waits for a key (idUserInterfaceLocal::SetBindHandler): a TGuiWindow, not owned</summary>
    BindHandler: TObject;
    /// <summary>The static buffer of idEditWindow::HandleEvent (MAX_EDITFIELD bytes): its bytes stay from one event to the next</summary>
    EditBuffer: TBytes;
    /// <summary>Sys_GetConsoleKey(false) and (true): the characters that open the console and are not typed in a field</summary>
    ConsoleKey: Integer;
    ConsoleKeyShifted: Integer;
    /// <summary>Where a window reads a file (the <c>source</c> of an edit window)</summary>
    FileSystem: IIdLibFileSystem;
    ActionUpRun: Boolean;
    /// <summary>The mouse cursor of the gui (CursorX and CursorY)</summary>
    CursorX: Single;
    CursorY: Single;
    /// <summary>The static text buffer of idWindow::DebugDraw: it is never cleared</summary>
    DebugBuffer: AnsiString;
    /// <summary>The registers of the last evaluation and the window that made it (idWindow::EvalRegs statics)</summary>
    EvalRegisters: TGuiRegisters;
    LastEvalWindow: TObject;
    /// <summary>
    ///   Creates the shared state with a default console key pair (the grave accent and tilde, 96 and 126), a
    ///   4096-byte edit buffer and an empty state dictionary that logs to <c>ALog</c>.
    /// </summary>
    constructor Create(const ALog: IIdLibLog);
    destructor Destroy; override;
    /// <summary>The dictionary behind the <c>gui::name</c> variables of this gui, owned by the context.</summary>
    property StateDict: TIdDict read FStateDict;
    /// <summary>The log the context was created with; it is also passed to the state dictionary.</summary>
    property Log: IIdLibLog read FLog;
  end;

implementation

constructor TGuiContext.Create(const ALog: IIdLibLog);
begin
  inherited Create;
  FLog := ALog;
  SetLength(EditBuffer, 4096);
  ConsoleKey := 96;
  ConsoleKeyShifted := 126;
  FStateDict := TIdDict.Create(ALog);
end;

destructor TGuiContext.Destroy;
begin
  Desktop := nil;
  FStateDict.Free;
  inherited Destroy;
end;

end.
