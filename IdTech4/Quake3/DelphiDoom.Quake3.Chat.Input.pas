{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the chat line typed in the game            }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software):                }
{  Con_MessageMode_f, Con_MessageMode2_f, Con_MessageMode3_f,                 }
{  Con_MessageMode4_f (cl_console.c), Message_Key, CL_KeyEvent, CL_CharEvent  }
{  (cl_keys.c).                                                               }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the    }
{  Quake III Arena source code and is therefore available under the GNU       }
{  General Public License, version 2 or (at your option) any later version.   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Chat.Input;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.GameHost.Types, DelphiDoom.GameHost.Events.Intf, DelphiDoom.Q3Host.Client.Intf,
  DelphiDoom.Platform.Clipboard.Intf, DelphiDoom.Quake3.DummyClient, DelphiDoom.Quake3.Console.Intf,
  DelphiDoom.Quake3.Console.Field;

type
  /// <summary>
  ///   Stands before the console and the input of the game. While the chat line is up (KEYCATCH_MESSAGE of the
  ///   keys of the client) the presses of keys and buttons and the wheel stop here; releases, focus and quit go
  ///   on. Enter sends the line as "say", "say_team" or "tell" to one player (only in a game, and only if something
  ///   was typed) and closes; Esc closes, also with the console open. An open console takes all the other keys first
  /// </summary>
  TQ3ChatInput = class(TInterfacedObject, IGameHostEventSink, IQ3ChatState, IQ3ChatLine)
  strict private
    const
      // chatField.widthInChars of messagemode (also 3 and 4) and of messagemode2
      SAY_WIDTH = 30;
      TEAM_WIDTH = 25;
      MAX_CLIENTS = 64;
      // chat_playerNum of a line that is not for one player
      NO_PLAYER = -1;
    type
      TKeys = set of Byte;
    var
      FNext: IGameHostEventSink;
      FKeys: IQ3HostKeys;
      FConsole: IQ3ConsoleState;
      FPhase: TFunc<TQ3DummyClientPhase>;
      FSend: TProc<AnsiString>;
      FClipboard: IClipboardText;
      FField: TQ3ConsoleField;
      FTeam: Boolean;
      FPlayer: Integer;
      FCrosshairPlayer: TFunc<Integer>;
      FLastAttacker: TFunc<Integer>;
      // keys pressed for the chat and not yet let go: their repeats never reach the game
      FSwallowed: TKeys;
    procedure KeyDown(const AEvent: TGameHostEvent);
    procedure ChatKey(const AEvent: TGameHostEvent);
    function TakesKey(const AEvent: TGameHostEvent): Boolean;
    procedure Submit;
    procedure Close;
    procedure Toggle(ATeam: Boolean);
    procedure ToggleToPlayer(const APlayer: TFunc<Integer>);
    class function IsSwallowable(AKey: Integer): Boolean; static;
  public
    /// <summary>
    ///   ANext takes what the chat does not; AKeys holds the key catchers; AConsole says whether the console is
    ///   open; APhase says how far the client is; ASend adds a reliable command; AClipboard (optional: without it
    ///   nothing is pasted) is what Ctrl+V reads; ACrosshairPlayer and ALastAttacker (optional: without them the
    ///   two commands do nothing) give the client number of messagemode3 and messagemode4. EArgumentNilException
    ///   if one of the required ones is missing
    /// </summary>
    constructor Create(const ANext: IGameHostEventSink; const AKeys: IQ3HostKeys; const AConsole: IQ3ConsoleState;
      const APhase: TFunc<TQ3DummyClientPhase>; const ASend: TProc<AnsiString>;
      const AClipboard: IClipboardText = nil; const ACrosshairPlayer: TFunc<Integer> = nil;
      const ALastAttacker: TFunc<Integer> = nil);
    destructor Destroy; override;
    /// <summary>The command "messagemode": the chat to everybody comes up, or goes away if a chat is up</summary>
    procedure MessageMode;
    /// <summary>The command "messagemode2": the same towards the team</summary>
    procedure MessageModeTeam;
    /// <summary>
    ///   The command "messagemode3": the chat to the player in the crosshair. With no player (or a number out of
    ///   the clients) nothing comes up or goes away, and a line already up is for everybody or the team again
    /// </summary>
    procedure MessageModeCrosshair;
    /// <summary>The command "messagemode4": the same towards who hit the player last</summary>
    procedure MessageModeAttacker;
    /// <inheritdoc/>
    procedure Post(const AEvent: TGameHostEvent);
    /// <inheritdoc/>
    function IsActive: Boolean;
    /// <inheritdoc/>
    function IsTeam: Boolean;
    /// <inheritdoc/>
    function VisibleText(out ACursorColumn: Integer): AnsiString;
  end;

implementation

uses
  Winapi.Windows, DelphiDoom.Q3Host.Client.Types, DelphiDoom.Quake3.Console.FieldKeys;

{ TQ3ChatInput }

constructor TQ3ChatInput.Create(const ANext: IGameHostEventSink; const AKeys: IQ3HostKeys;
  const AConsole: IQ3ConsoleState; const APhase: TFunc<TQ3DummyClientPhase>; const ASend: TProc<AnsiString>;
  const AClipboard: IClipboardText; const ACrosshairPlayer: TFunc<Integer>; const ALastAttacker: TFunc<Integer>);
begin
  inherited Create;
  if not Assigned(ANext) then
    raise EArgumentNilException.Create('ANext');
  if not Assigned(AKeys) then
    raise EArgumentNilException.Create('AKeys');
  if not Assigned(AConsole) then
    raise EArgumentNilException.Create('AConsole');
  if not Assigned(APhase) then
    raise EArgumentNilException.Create('APhase');
  if not Assigned(ASend) then
    raise EArgumentNilException.Create('ASend');
  FNext := ANext;
  FKeys := AKeys;
  FConsole := AConsole;
  FPhase := APhase;
  FSend := ASend;
  FClipboard := AClipboard;
  FCrosshairPlayer := ACrosshairPlayer;
  FLastAttacker := ALastAttacker;
  FPlayer := NO_PLAYER;
  FField := TQ3ConsoleField.Create;
end;

destructor TQ3ChatInput.Destroy;
begin
  FField.Free;
  inherited Destroy;
end;

class function TQ3ChatInput.IsSwallowable(AKey: Integer): Boolean;
begin
  Result := (AKey >= 0) and (AKey <= High(Byte));
end;

function TQ3ChatInput.IsActive: Boolean;
begin
  Result := FKeys.GetCatcher and Q3_KEYCATCH_MESSAGE <> 0;
end;

function TQ3ChatInput.IsTeam: Boolean;
begin
  Result := FTeam;
end;

function TQ3ChatInput.VisibleText(out ACursorColumn: Integer): AnsiString;
begin
  Result := FField.VisibleText(ACursorColumn);
end;

// cls.keyCatchers ^= KEYCATCH_MESSAGE
procedure TQ3ChatInput.Toggle(ATeam: Boolean);
begin
  FTeam := ATeam;
  FField.Clear;
  if ATeam then
    FField.WidthInChars := TEAM_WIDTH
  else
    FField.WidthInChars := SAY_WIDTH;
  FKeys.SetCatcher(FKeys.GetCatcher xor Q3_KEYCATCH_MESSAGE);
end;

procedure TQ3ChatInput.MessageMode;
begin
  FPlayer := NO_PLAYER;
  Toggle(False);
end;

procedure TQ3ChatInput.MessageModeTeam;
begin
  FPlayer := NO_PLAYER;
  Toggle(True);
end;

// Con_MessageMode3_f: chat_playerNum is written even when the command then does nothing
procedure TQ3ChatInput.ToggleToPlayer(const APlayer: TFunc<Integer>);
begin
  if not Assigned(APlayer) then
    Exit;
  FPlayer := APlayer();
  if (FPlayer < 0) or (FPlayer >= MAX_CLIENTS) then
    FPlayer := NO_PLAYER
  else
    Toggle(False);
end;

procedure TQ3ChatInput.MessageModeCrosshair;
begin
  ToggleToPlayer(FCrosshairPlayer);
end;

procedure TQ3ChatInput.MessageModeAttacker;
begin
  ToggleToPlayer(FLastAttacker);
end;

procedure TQ3ChatInput.Close;
begin
  FKeys.SetCatcher(FKeys.GetCatcher and not Q3_KEYCATCH_MESSAGE);
  FField.Clear;
end;

procedure TQ3ChatInput.Submit;
const
  SAY_COMMANDS: array[Boolean] of AnsiString = ('say', 'say_team');
var
  LCommand: AnsiString;
begin
  // CL_AddReliableCommand, not the command buffer: the text is not parsed here
  if (FField.Text <> '') and (FPhase() = TQ3DummyClientPhase.Playing) then
  begin
    if FPlayer <> NO_PLAYER then
      LCommand := 'tell ' + AnsiString(IntToStr(FPlayer))
    else
      LCommand := SAY_COMMANDS[FTeam];
    FSend(LCommand + ' "' + FField.Text + '"' + #10);
  end;
  Close;
end;

procedure TQ3ChatInput.ChatKey(const AEvent: TGameHostEvent);
begin
  case AEvent.VirtualKey of
    VK_ESCAPE:
      Close;
    VK_RETURN:
      Submit;
  else
    TQ3FieldKeys.Apply(FField, AEvent, FClipboard);
  end;
end;

// CL_KeyEvent: the console key and an open console come first, but Esc closes the chat before the console
function TQ3ChatInput.TakesKey(const AEvent: TGameHostEvent): Boolean;
begin
  if not IsActive then
    Result := False
  else if AEvent.VirtualKey = VK_ESCAPE then
    Result := True
  else
    Result := (AEvent.ScanCode <> Q3_SCAN_CONSOLE) and not FConsole.IsOpen;
end;

procedure TQ3ChatInput.KeyDown(const AEvent: TGameHostEvent);
begin
  if TakesKey(AEvent) then
  begin
    ChatKey(AEvent);
    if IsSwallowable(AEvent.VirtualKey) then
      Include(FSwallowed, Byte(AEvent.VirtualKey));
  end
  // the repeats of the Esc or Enter that has just closed the chat must not end the program or act in the game
  else if not (IsSwallowable(AEvent.VirtualKey) and (Byte(AEvent.VirtualKey) in FSwallowed)) then
    FNext.Post(AEvent);
end;

procedure TQ3ChatInput.Post(const AEvent: TGameHostEvent);
begin
  case AEvent.Kind of
    hekKeyDown:
      KeyDown(AEvent);
    hekKeyUp:
      begin
        if IsSwallowable(AEvent.VirtualKey) then
          Exclude(FSwallowed, Byte(AEvent.VirtualKey));
        FNext.Post(AEvent);
      end;
    hekMouseDown, hekMouseWheel:
      if FConsole.IsOpen or not IsActive then
        FNext.Post(AEvent);
  else
    begin
      // the releases are lost with the focus
      if (AEvent.Kind = hekActive) and not AEvent.Focused then
        FSwallowed := [];
      FNext.Post(AEvent);
    end;
  end;
end;

end.
