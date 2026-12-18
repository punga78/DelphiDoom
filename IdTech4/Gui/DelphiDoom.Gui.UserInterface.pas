{******************************************************************************}
{                                                                              }
{  DelphiDoom: gui library - TGuiUserInterface, a .gui of Doom 3               }
{                                                                              }
{  Port of the GUI of Doom 3 (id Software, GPL v3): ui\UserInterface.cpp,      }
{  UserInterfaceLocal.h (idUserInterfaceLocal: InitFromFile, the state, time   }
{  and events). Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media       }
{  company.                                                                    }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Gui.UserInterface;

interface

uses
  DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.IdLib.IdLibFileData, DelphiDoom.Gui.Context, DelphiDoom.Gui.Window, DelphiDoom.Gui.Window.Factory,
  DelphiDoom.Gui.Window.Intf, DelphiDoom.Gui.Regs.Intf, DelphiDoom.Gui.Window.Keys, DelphiDoom.Gui.Display.FloatMask, DelphiDoom.Gui.SaveStream;

type
  TGuiUserInterface = class;

  /// <summary>Called when a gui has read a file (the manager then keeps it: guis.Append in InitFromFile)</summary>
  TGuiReadNotify = reference to procedure(const AGui: TGuiUserInterface);

  /// <summary>
  ///   idUserInterfaceLocal: reads a .gui (<c>InitFromFile</c>), owns the desktop window and the
  ///   dictionary of the <c>gui::</c> variables, and passes the time and the events to the windows
  ///   (<c>RunFrame</c>, <c>StateChanged</c>, <c>Activate</c>, <c>Trigger</c>, <c>HandleNamedEvent</c>). No drawing
  ///   and no input: the game, the sounds, the fonts, the language and the tables come as interfaces
  ///   (all optional). Not ported: the manager (<c>idUserInterfaceManagerLocal</c>: the list of guis,
  ///   reloading, uniqueness), the cursor, key bindings and the save game and demo files.
  /// </summary>
  TGuiUserInterface = class
  strict private
    FFileSystem: IIdLibFileSystem;
    FLog: IIdLibLog;
    FFactory: TGuiWindowFactory;
    FContext: TGuiContext;
    FDesktop: TGuiWindow;
    FInteractive: Boolean;
    FStrict: Boolean;
    FLoading: Boolean;
    FRefs: Integer;
    FUniqued: Boolean;
    FTimeStamp: Int64;
    FOnRead: TGuiReadNotify;
    function GetTime: Integer;
    function GetActive: Boolean;
    function GetSourceFile: AnsiString;
    function GetPendingCommand: AnsiString;
    procedure SetPendingCommand(const AValue: AnsiString);
    procedure SetStrict(const AValue: Boolean);
  public
    /// <summary>The factory is owned; the services are optional</summary>
    constructor Create(const AFileSystem: IIdLibFileSystem; const ALog: IIdLibLog; const AFactory: TGuiWindowFactory;
      const AGameHost: IGuiGameHost = nil; const ALanguage: IGuiLanguage = nil; const ATables: IGuiTables = nil;
      const AFonts: IGuiFontLookup = nil);
    destructor Destroy; override;
    /// <summary>
    ///   InitFromFile: parses the first <c>windowDef</c> of the file (the other text is skipped). True also
    ///   when the file does not exist (the desktop is then "Invalid GUI" as in the original) or does not parse
    ///   (the parser reports it); an empty name is False. In strict mode a window that does not
    ///   parse raises <c>EGuiWindowParseException</c>.
    /// </summary>
    function InitFromFile(const AName: AnsiString; const ARebuild: Boolean = True): Boolean;
    /// <summary>Time and the events of the windows of a frame (what Redraw does for the desktop, without the drawing)</summary>
    procedure RunFrame(const ATime: Integer);
    /// <summary>idUserInterfaceLocal::Redraw: the desktop is drawn with the screen (640 by 480) as the first clipping rectangle</summary>
    procedure Redraw(const ATime: Integer);
    /// <summary>idUserInterfaceLocal::HandleEvent: the mouse moves the cursor of the gui, then the desktop handles the event</summary>
    function HandleEvent(const AEvent: TGuiSysEvent; const ATime: Integer; var AUpdateVisuals: Boolean): AnsiString;
    /// <summary>
    ///   Runs the <c>namedEvent</c> scripts called <c>AEventName</c> (compared without case) in the desktop
    ///   and in every window below it; an unknown name does nothing.
    /// </summary>
    procedure HandleNamedEvent(const AEventName: AnsiString);
    /// <summary>
    ///   Tells the desktop that the state dictionary changed: sets the gui time to <c>ATime</c>, lets the
    ///   windows re-read their bound variables, then recomputes <c>Interactive</c> (False if the state has
    ///   <c>noninteractive</c> set).
    /// </summary>
    /// <param name="ATime">The time in milliseconds.</param>
    /// <param name="ARedraw">True when the change must also redraw the windows.</param>
    procedure StateChanged(const ATime: Integer; const ARedraw: Boolean);
    /// <summary>Activate: the commands that the windows left for the game</summary>
    function Activate(const AActivate: Boolean; const ATime: Integer): AnsiString;
    /// <summary>
    ///   Sets the gui time to <c>ATime</c>, runs the <c>onTrigger</c> script of the desktop and of every
    ///   window below it, then refreshes the windows as <c>StateChanged</c> does, with redraw.
    /// </summary>
    procedure Trigger(const ATime: Integer);
    /// <summary>Sets a key of the state dictionary (the <c>gui::</c> variables) to a string.</summary>
    procedure SetStateString(const AName, AValue: AnsiString);
    /// <summary>Sets a key of the state dictionary to a boolean, stored as "1" or "0".</summary>
    procedure SetStateBool(const AName: AnsiString; const AValue: Boolean);
    /// <summary>Sets a key of the state dictionary to an integer, stored as its decimal text.</summary>
    procedure SetStateInt(const AName: AnsiString; const AValue: Integer);
    /// <summary>Sets a key of the state dictionary to a float, stored as text with six decimals.</summary>
    procedure SetStateFloat(const AName: AnsiString; const AValue: Single);
    /// <summary>
    ///   Reads a key of the state dictionary as text.
    /// </summary>
    /// <param name="ADefault">Returned if the key is not in the dictionary.</param>
    function GetStateString(const AName: AnsiString; const ADefault: AnsiString = ''): AnsiString;
    /// <summary>
    ///   Reads a key of the state dictionary as a boolean (a non-zero number is True).
    /// </summary>
    /// <param name="ADefault">Text parsed when the key is missing; "0" by default, so False.</param>
    function GetStateBool(const AName: AnsiString; const ADefault: AnsiString = '0'): Boolean;
    /// <summary>
    ///   Reads a key of the state dictionary as an integer, with the atoi rules of the original.
    /// </summary>
    /// <param name="ADefault">Text parsed when the key is missing; "0" by default.</param>
    function GetStateInt(const AName: AnsiString; const ADefault: AnsiString = '0'): Integer;
    /// <summary>
    ///   Reads a key of the state dictionary as a float, with the atof rules of the original.
    /// </summary>
    /// <param name="ADefault">Text parsed when the key is missing; "0" by default.</param>
    function GetStateFloat(const AName: AnsiString; const ADefault: AnsiString = '0'): Single;
    /// <summary>Removes a key from the state dictionary; a key that is not there is ignored.</summary>
    procedure DeleteStateVar(const AName: AnsiString);
    /// <summary>idUserInterfaceLocal::WriteToSaveGame: the state of the gui and of its windows (the .gui is read again before a load)</summary>
    procedure WriteToSaveGame(const AWriter: TGuiSaveWriter);
    /// <summary>
    ///   Reads what <c>WriteToSaveGame</c> wrote: the state dictionary (replaced), the active, interactive
    ///   and uniqued flags, the time, the pending and return commands, the cursor and then the windows. The
    ///   .gui file must already have been read with <c>InitFromFile</c>.
    /// </summary>
    /// <param name="AReader">Positioned at the start of the gui.</param>
    /// <exception cref="EGuiSaveException">The number of state keys is negative or over one million.</exception>
    procedure ReadFromSaveGame(const AReader: TGuiSaveReader);
    /// <summary>SetKeyBindingNames: the state of each bind window gets the names of the keys bound to it</summary>
    procedure SetKeyBindingNames;
    /// <summary>
    ///   Counts one more user of the gui (not a COM reference: nothing is freed when the count falls).
    /// </summary>
    procedure AddRef;
    /// <summary>Sets the count of the users to zero.</summary>
    procedure ClearRefs;
    /// <summary>The time of the file when the gui was read (idUserInterfaceLocal::GetTimeStamp): Reload compares it</summary>
    property TimeStamp: Int64 read FTimeStamp;
    /// <summary>
    ///   Notification called once the file has been read by <c>InitFromFile</c>; nil if nobody listens.
    /// </summary>
    property OnRead: TGuiReadNotify read FOnRead write FOnRead;
    /// <summary>Number of users counted with <c>AddRef</c>.</summary>
    property Refs: Integer read FRefs;
    /// <summary>True if the gui is private to its user and is not shared by the manager.</summary>
    property Uniqued: Boolean read FUniqued write FUniqued;
    /// <summary>The root window, created by <c>InitFromFile</c> (nil before). The gui owns it.</summary>
    property Desktop: TGuiWindow read FDesktop;
    /// <summary>
    ///   The shared state of the gui: state dictionary, time, services, pending command. The gui owns it.
    /// </summary>
    property Context: TGuiContext read FContext;
    /// <summary>True if the desktop wants the mouse and the keys; recomputed by <c>StateChanged</c>.</summary>
    property Interactive: Boolean read FInteractive;
    /// <summary>
    ///   If True, a window that does not parse raises <c>EGuiWindowParseException</c> instead of only
    ///   reporting the error; used by the tests.
    /// </summary>
    property StrictParsing: Boolean read FStrict write SetStrict;
    /// <summary>Name of the .gui file given to <c>InitFromFile</c>.</summary>
    property SourceFile: AnsiString read GetSourceFile;
    /// <summary>
    ///   The time of the last call that set it (<c>StateChanged</c>, <c>Trigger</c>, <c>Activate</c>), in
    ///   milliseconds.
    /// </summary>
    property Time: Integer read GetTime;
    /// <summary>True between an <c>Activate(True)</c> and the next <c>Activate(False)</c>.</summary>
    property Active: Boolean read GetActive;
    /// <summary>
    ///   Console commands that the windows left for the game to run, joined with " ; "; <c>Activate</c> also
    ///   returns them.
    /// </summary>
    property PendingCommand: AnsiString read GetPendingCommand write SetPendingCommand;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Scanner.IdDict, DelphiDoom.Gui.WinVar.Base, DelphiDoom.Scanner.IdParser, DelphiDoom.IdLib.Text.Token, DelphiDoom.IdLib.Text.Types,
  DelphiDoom.IdLib.Text.Strings, DelphiDoom.Gui.Rectangle, DelphiDoom.IdLib.Math.Vec4, DelphiDoom.Gui.Window.Types;

const
  STheSaveGameHasKeysInTheState = 'the save game has %d keys in the state of a gui';

constructor TGuiUserInterface.Create(const AFileSystem: IIdLibFileSystem; const ALog: IIdLibLog;
  const AFactory: TGuiWindowFactory; const AGameHost: IGuiGameHost; const ALanguage: IGuiLanguage;
  const ATables: IGuiTables; const AFonts: IGuiFontLookup);
begin
  inherited Create;
  FFileSystem := AFileSystem;
  FLog := ALog;
  FFactory := AFactory;
  FContext := TGuiContext.Create(ALog);
  FContext.GameHost := AGameHost;
  FContext.Language := ALanguage;
  FContext.Tables := ATables;
  FContext.Fonts := AFonts;
  FContext.FileSystem := AFileSystem;
  FRefs := 1;
  FFactory.Attach(FContext);
  // so the register evaluation of the parse does not get a bogus time
  FContext.Time := 0;
end;

destructor TGuiUserInterface.Destroy;
begin
  FContext.Desktop := nil;
  FDesktop.Free;
  FContext.Free;
  FFactory.Free;
  inherited Destroy;
end;

procedure TGuiUserInterface.WriteToSaveGame(const AWriter: TGuiSaveWriter);
var
  LIndex: Integer;
  LKeyValue: TIdKeyValue;
begin
  AWriter.WriteInt(FContext.StateDict.GetNumKeyVals);
  for LIndex := 0 to FContext.StateDict.GetNumKeyVals - 1 do
    if FContext.StateDict.TryGetKeyVal(LIndex, LKeyValue) then
    begin
      AWriter.WriteString(LKeyValue.Key);
      AWriter.WriteString(LKeyValue.Value);
    end;
  AWriter.WriteBool(FContext.Active);
  AWriter.WriteBool(FInteractive);
  AWriter.WriteBool(FUniqued);
  AWriter.WriteInt(FContext.Time);
  AWriter.WriteString('');
  AWriter.WriteString(FContext.PendingCommand);
  AWriter.WriteString(FContext.ReturnCommand);
  AWriter.WriteFloat(FContext.CursorX);
  AWriter.WriteFloat(FContext.CursorY);
  FDesktop.WriteToSaveGame(AWriter);
end;

procedure TGuiUserInterface.ReadFromSaveGame(const AReader: TGuiSaveReader);
var
  LCount, LIndex: Integer;
  LKey: AnsiString;
begin
  LCount := AReader.ReadInt;
  if (LCount < 0) or (LCount > 1000000) then
    raise EGuiSaveException.CreateFmt(STheSaveGameHasKeysInTheState, [LCount]);
  FContext.StateDict.Clear;
  for LIndex := 0 to LCount - 1 do
  begin
    LKey := AReader.ReadString;
    FContext.StateDict.SetValue(LKey, AReader.ReadString);
  end;
  FContext.Active := AReader.ReadBool;
  FInteractive := AReader.ReadBool;
  FUniqued := AReader.ReadBool;
  FContext.Time := AReader.ReadInt;
  AReader.ReadString;
  FContext.PendingCommand := AReader.ReadString;
  FContext.ReturnCommand := AReader.ReadString;
  FContext.CursorX := AReader.ReadFloat;
  FContext.CursorY := AReader.ReadFloat;
  FDesktop.ReadFromSaveGame(AReader);
end;

procedure TGuiUserInterface.SetKeyBindingNames;

  procedure Recurse(const AWindow: TGuiWindow);
  var
    LOwner: IGuiWindowNode;
    LVar: TGuiWinVar;
    LIndex: Integer;
  begin
    LVar := AWindow.GetWinVarByName('bind', False, LOwner);
    if Assigned(LVar) and Assigned(FContext.KeyBindings) then
      SetStateString(LVar.GetName, FContext.KeyBindings.KeysFromBinding(LVar.GetName));
    for LIndex := 0 to AWindow.ChildCount - 1 do
      Recurse(AWindow.Children[LIndex]);
  end;

begin
  if Assigned(FDesktop) then
    Recurse(FDesktop);
end;

procedure TGuiUserInterface.AddRef;
begin
  Inc(FRefs);
end;

procedure TGuiUserInterface.ClearRefs;
begin
  FRefs := 0;
end;

procedure TGuiUserInterface.SetStrict(const AValue: Boolean);
begin
  FStrict := AValue;
end;

function TGuiUserInterface.GetTime: Integer;
begin
  Result := FContext.Time;
end;

function TGuiUserInterface.GetActive: Boolean;
begin
  Result := FContext.Active;
end;

function TGuiUserInterface.GetSourceFile: AnsiString;
begin
  Result := FContext.SourceFile;
end;

function TGuiUserInterface.GetPendingCommand: AnsiString;
begin
  Result := FContext.PendingCommand;
end;

procedure TGuiUserInterface.SetPendingCommand(const AValue: AnsiString);
begin
  FContext.PendingCommand := AValue;
end;

function TGuiUserInterface.InitFromFile(const AName: AnsiString; const ARebuild: Boolean): Boolean;
var
  LMask: IInterface;
  LParser: TIdParser;
  LToken: TIdToken;
  LParsed: Boolean;
  LStamp: TIdLibFileData;
begin
  LMask := TGuiFloatMask.Enter;
  if AName = '' then
    Exit(False);
  FContext.SourceFile := AName;
  FLoading := True;
  if ARebuild or (not Assigned(FDesktop)) then
  begin
    FContext.Desktop := nil;
    FreeAndNil(FDesktop);
    FContext.LastEvalWindow := nil;
    FDesktop := TGuiWindow.Create(FContext, FFactory.GetCreator());
    FContext.Desktop := FDesktop;
  end;
  FContext.StateDict.SetValue('text', 'Test Text!');
  if FFileSystem.TryReadFile(AName, False, LStamp) then
    FTimeStamp := LStamp.Timestamp;
  LParser := TIdParser.Create(LEXFL_NOFATALERRORS or LEXFL_NOSTRINGCONCAT or LEXFL_ALLOWMULTICHARLITERALS or
    LEXFL_ALLOWBACKSLASHSTRINGCONCAT, FLog, FFileSystem);
  try
    if LParser.LoadFile(AName) then
    begin
      LToken := TIdToken.Create;
      while LParser.ReadToken(LToken) do
        if TIdStrings.Icmp(LToken.Text, 'windowDef') = 0 then
        begin
          LParsed := FDesktop.Parse(LParser, ARebuild);
          if LParsed then
          begin
            FDesktop.SetFlag(WIN_DESKTOP);
            FDesktop.FixupParms;
          end
          else if FStrict then
            raise EGuiWindowParseException.Create(string(AName), LParser.LineNum, 'the window does not parse');
        end;
      FContext.StateDict.SetValue('name', AName);
    end
    else
    begin
      if Assigned(FLog) then
        FLog.Warning(Format('Couldn''t load gui: ''%s''', [string(AName)]));
      FDesktop.SetInitialState('Desktop');
      FDesktop.SetFlag(WIN_DESKTOP);
      FDesktop.Text.Value := AnsiString(Format('Invalid GUI: %s', [string(AName)]));
      FDesktop.Rect.Value := TGuiRectangle.Create(0.0, 0.0, 640.0, 480.0);
      FDesktop.ForeColor.Value := TIdVec4.Create(1.0, 1.0, 1.0, 1.0);
      FDesktop.BackColor.Value := TIdVec4.Create(0.0, 0.0, 0.0, 1.0);
      FDesktop.SetupFromState;
    end;
  finally
    LParser.Free;
  end;
  FInteractive := FDesktop.Interactive;
  if Assigned(FOnRead) then
    FOnRead(Self);
  FLoading := False;
  Result := True;
end;

procedure TGuiUserInterface.RunFrame(const ATime: Integer);
var
  LMask: IInterface;
begin
  LMask := TGuiFloatMask.Enter;
  FContext.Time := ATime;
  if Assigned(FDesktop) then
    FDesktop.RunTimeEvents(ATime);
end;

procedure TGuiUserInterface.Redraw(const ATime: Integer);
var
  LMask: IInterface;
begin
  LMask := TGuiFloatMask.Enter;
  if Assigned(FContext.Cvars) and (FContext.Cvars.GetInteger('r_skipGuiShaders') > 5) then
    Exit;
  if (not FLoading) and Assigned(FDesktop) and Assigned(FContext.DrawContext) then
  begin
    FContext.Time := ATime;
    FContext.DrawContext.PushClipRect(0, 0, 640, 480);
    FDesktop.Redraw(0, 0);
    FContext.DrawContext.PopClipRect;
  end;
end;

function TGuiUserInterface.HandleEvent(const AEvent: TGuiSysEvent; const ATime: Integer;
  var AUpdateVisuals: Boolean): AnsiString;
var
  LMask: IInterface;
  LHandler: TGuiWindow;
begin
  LMask := TGuiFloatMask.Enter;
  FContext.Time := ATime;
  if Assigned(FContext.BindHandler) and (AEvent.EventType = GUI_SE_KEY) and (AEvent.Value2 = 1) then
  begin
    LHandler := TGuiWindow(FContext.BindHandler);
    FContext.BindHandler := nil;
    Exit(LHandler.HandleEvent(AEvent, AUpdateVisuals));
  end;
  if AEvent.EventType = GUI_SE_MOUSE then
  begin
    FContext.CursorX := FContext.CursorX + AEvent.Value;
    FContext.CursorY := FContext.CursorY + AEvent.Value2;
    if FContext.CursorX < 0 then
      FContext.CursorX := 0;
    if FContext.CursorY < 0 then
      FContext.CursorY := 0;
  end;
  if Assigned(FDesktop) then
    Result := FDesktop.HandleEvent(AEvent, AUpdateVisuals)
  else
    Result := '';
end;

procedure TGuiUserInterface.HandleNamedEvent(const AEventName: AnsiString);
var
  LMask: IInterface;
begin
  LMask := TGuiFloatMask.Enter;
  if Assigned(FDesktop) then
    FDesktop.RunNamedEvent(AEventName);
end;

procedure TGuiUserInterface.StateChanged(const ATime: Integer; const ARedraw: Boolean);
var
  LMask: IInterface;
begin
  LMask := TGuiFloatMask.Enter;
  FContext.Time := ATime;
  if Assigned(FDesktop) then
    FDesktop.StateChanged(ARedraw);
  if FContext.StateDict.GetBool('noninteractive') then
    FInteractive := False
  else
    FInteractive := Assigned(FDesktop) and FDesktop.Interactive;
end;

function TGuiUserInterface.Activate(const AActivate: Boolean; const ATime: Integer): AnsiString;
var
  LMask: IInterface;
begin
  LMask := TGuiFloatMask.Enter;
  FContext.Time := ATime;
  FContext.Active := AActivate;
  Result := '';
  if Assigned(FDesktop) then
    FDesktop.Activate(AActivate, Result);
end;

procedure TGuiUserInterface.Trigger(const ATime: Integer);
var
  LMask: IInterface;
begin
  LMask := TGuiFloatMask.Enter;
  FContext.Time := ATime;
  if Assigned(FDesktop) then
    FDesktop.Trigger;
end;

procedure TGuiUserInterface.SetStateString(const AName, AValue: AnsiString);
begin
  FContext.StateDict.SetValue(AName, AValue);
end;

procedure TGuiUserInterface.SetStateBool(const AName: AnsiString; const AValue: Boolean);
begin
  FContext.StateDict.SetBool(AName, AValue);
end;

procedure TGuiUserInterface.SetStateInt(const AName: AnsiString; const AValue: Integer);
begin
  FContext.StateDict.SetInt(AName, AValue);
end;

procedure TGuiUserInterface.SetStateFloat(const AName: AnsiString; const AValue: Single);
begin
  FContext.StateDict.SetFloat(AName, AValue);
end;

function TGuiUserInterface.GetStateString(const AName, ADefault: AnsiString): AnsiString;
begin
  Result := FContext.StateDict.GetString(AName, ADefault);
end;

function TGuiUserInterface.GetStateBool(const AName, ADefault: AnsiString): Boolean;
begin
  Result := FContext.StateDict.GetBool(AName, ADefault);
end;

function TGuiUserInterface.GetStateInt(const AName, ADefault: AnsiString): Integer;
begin
  Result := FContext.StateDict.GetInt(AName, ADefault);
end;

function TGuiUserInterface.GetStateFloat(const AName, ADefault: AnsiString): Single;
begin
  Result := FContext.StateDict.GetFloat(AName, ADefault);
end;

procedure TGuiUserInterface.DeleteStateVar(const AName: AnsiString);
begin
  FContext.StateDict.Delete(AName);
end;

end.
