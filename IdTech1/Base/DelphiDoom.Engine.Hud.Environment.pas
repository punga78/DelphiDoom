{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the heads-up display reads and writes the game         }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Hud.Environment;

{$I Doom32.inc}

interface

uses
  d_player,
  DelphiDoom.Hud.Intf;

type
  /// <summary>
  ///   What IdTech1\Hud asks of the game, answered from the globals of the engine (the players, the
  ///   network game, the settings, the strings that the Dehacked patches change, the sounds): one
  ///   object, six small contracts. The drawing of the heads-up display asks it for the player
  /// </summary>
  TEngineHudEnvironment = class(TInterfacedObject, IHudFlags, IHudPlayers, IHudPlayerMessage,
    IHudSettings, IHudChatSound, IHudEcho)
  strict private
    FPlayer: Pplayer_t;
  public
    { IHudFlags }
    /// <inheritdoc/>
    function GetChatOn: Boolean;
    /// <inheritdoc/>
    procedure SetChatOn(const AValue: Boolean);
    /// <inheritdoc/>
    function GetMessageForced: Boolean;
    /// <inheritdoc/>
    procedure SetMessageForced(const AValue: Boolean);
    { IHudPlayers }
    /// <inheritdoc/>
    function IsNetGame: Boolean;
    /// <inheritdoc/>
    function ConsolePlayerIndex: Integer;
    /// <inheritdoc/>
    function IsInGame(const AIndex: Integer): Boolean;
    /// <inheritdoc/>
    function ChatChar(const AIndex: Integer): Byte;
    /// <inheritdoc/>
    procedure ClearChatChar(const AIndex: Integer);
    { IHudPlayerMessage }
    /// <inheritdoc/>
    procedure AttachConsolePlayer;
    /// <inheritdoc/>
    function ReadMessage: string;
    /// <inheritdoc/>
    procedure WriteMessage(const AValue: string);
    { IHudSettings }
    /// <inheritdoc/>
    function IsFrench: Boolean;
    /// <inheritdoc/>
    function AreMessagesShown: Boolean;
    /// <inheritdoc/>
    function DestinationKeyCode(const AIndex: Integer): Integer;
    /// <inheritdoc/>
    function ChatMacro(const AIndex: Integer): string;
    /// <inheritdoc/>
    function PlayerName(const AIndex: Integer): string;
    /// <inheritdoc/>
    function QueueFullMessage: string;
    /// <inheritdoc/>
    function TalkToSelfMessage(const ALevel: Integer): string;
    { IHudChatSound }
    /// <inheritdoc/>
    procedure PlayChatSound;
    { IHudEcho }
    /// <inheritdoc/>
    procedure Echo(const AText: string);
    /// <summary>The player of this computer, nil until the first level starts (plr)</summary>
    property Player: Pplayer_t read FPlayer;
  end;

implementation

uses
  d_delphi,
  doomdef,
  doomstat,
  g_game,
  hu_stuff,
  m_menu,
{$IF DEFINED(HERETIC)}
  h_strings
{$ELSEIF DEFINED(HEXEN)}
  xn_strings
{$ELSE}
  d_englsh
{$ENDIF}
{$IF DEFINED(DOOM) OR DEFINED(STRIFE)}
  ,
  s_sound,
  sounddata
{$ENDIF}
  ;

{ TEngineHudEnvironment }

function TEngineHudEnvironment.GetChatOn: Boolean;
begin
  Result := THudRoutines.chat_on;
end;

procedure TEngineHudEnvironment.SetChatOn(const AValue: Boolean);
begin
  THudRoutines.chat_on := AValue;
end;

function TEngineHudEnvironment.GetMessageForced: Boolean;
begin
  Result := THudRoutines.message_dontfuckwithme;
end;

procedure TEngineHudEnvironment.SetMessageForced(const AValue: Boolean);
begin
  THudRoutines.message_dontfuckwithme := AValue;
end;

function TEngineHudEnvironment.IsNetGame: Boolean;
begin
  Result := TGameSession.NetGame;
end;

function TEngineHudEnvironment.ConsolePlayerIndex: Integer;
begin
  Result := TGameSession.ConsolePlayer;
end;

function TEngineHudEnvironment.IsInGame(const AIndex: Integer): Boolean;
begin
  Result := TGameSession.PlayerInGame[AIndex];
end;

function TEngineHudEnvironment.ChatChar(const AIndex: Integer): Byte;
begin
  Result := TGameSession.Players[AIndex].cmd.chatchar;
end;

procedure TEngineHudEnvironment.ClearChatChar(const AIndex: Integer);
begin
  TGameSession.Players[AIndex].cmd.chatchar := 0;
end;

procedure TEngineHudEnvironment.AttachConsolePlayer;
begin
  FPlayer := @TGameSession.Players[TGameSession.ConsolePlayer];
end;

function TEngineHudEnvironment.ReadMessage: string;
begin
  if not Assigned(FPlayer) then
    Result := ''
  else
    Result := string(FPlayer._message);
end;

procedure TEngineHudEnvironment.WriteMessage(const AValue: string);
begin
  if Assigned(FPlayer) then
    FPlayer._message := ShortString(AValue);
end;

function TEngineHudEnvironment.IsFrench: Boolean;
begin
  Result := TGameStatState.language = french;
end;

function TEngineHudEnvironment.AreMessagesShown: Boolean;
begin
  Result := showMessages <> 0;
end;

function TEngineHudEnvironment.DestinationKeyCode(const AIndex: Integer): Integer;
var
  LKeys: string;
begin
{$IFDEF STRIFE}
  LKeys := key_multi_msgplayer[AIndex];
{$ELSE}
  LKeys := destination_keys[AIndex];
{$ENDIF}
  if LKeys = '' then
    Result := -1
  else
    Result := Ord(LKeys[1]);
end;

function TEngineHudEnvironment.ChatMacro(const AIndex: Integer): string;
begin
  Result := chat_macros[AIndex];
end;

function TEngineHudEnvironment.PlayerName(const AIndex: Integer): string;
begin
  Result := player_names[AIndex];
end;

function TEngineHudEnvironment.QueueFullMessage: string;
begin
  // the texts of Doom are in TDoomTexts (issue #278); the other games still have the variables
{$IF DEFINED(DOOM)}
  Result := TDoomTexts.HUSTR_MSGU;
{$ELSEIF DEFINED(STRIFE)}
  Result := TStrifeTexts.HUSTR_MSGU;
{$ELSEIF DEFINED(HERETIC)}
  Result := THereticTexts.HUSTR_MSGU;
{$ELSEIF DEFINED(HEXEN)}
  Result := THexenTexts.HUSTR_MSGU;
{$ELSE}
  Result := HUSTR_MSGU;
{$IFEND}
end;

function TEngineHudEnvironment.TalkToSelfMessage(const ALevel: Integer): string;
begin
{$IF DEFINED(DOOM)}
  case ALevel of
    1: Result := TDoomTexts.HUSTR_TALKTOSELF1;
    2: Result := TDoomTexts.HUSTR_TALKTOSELF2;
    3: Result := TDoomTexts.HUSTR_TALKTOSELF3;
    4: Result := TDoomTexts.HUSTR_TALKTOSELF4;
  else
    Result := TDoomTexts.HUSTR_TALKTOSELF5;
  end;
{$ELSEIF DEFINED(STRIFE)}
  case ALevel of
    1: Result := TStrifeTexts.HUSTR_TALKTOSELF1;
    2: Result := TStrifeTexts.HUSTR_TALKTOSELF2;
    3: Result := TStrifeTexts.HUSTR_TALKTOSELF3;
    4: Result := TStrifeTexts.HUSTR_TALKTOSELF4;
  else
    Result := TStrifeTexts.HUSTR_TALKTOSELF5;
  end;
{$ELSEIF DEFINED(HERETIC)}
  case ALevel of
    1: Result := THereticTexts.HUSTR_TALKTOSELF1;
    2: Result := THereticTexts.HUSTR_TALKTOSELF2;
    3: Result := THereticTexts.HUSTR_TALKTOSELF3;
    4: Result := THereticTexts.HUSTR_TALKTOSELF4;
  else
    Result := THereticTexts.HUSTR_TALKTOSELF5;
  end;
{$ELSEIF DEFINED(HEXEN)}
  case ALevel of
    1: Result := THexenTexts.HUSTR_TALKTOSELF1;
    2: Result := THexenTexts.HUSTR_TALKTOSELF2;
    3: Result := THexenTexts.HUSTR_TALKTOSELF3;
    4: Result := THexenTexts.HUSTR_TALKTOSELF4;
  else
    Result := THexenTexts.HUSTR_TALKTOSELF5;
  end;
{$ELSE}
  case ALevel of
    1: Result := HUSTR_TALKTOSELF1;
    2: Result := HUSTR_TALKTOSELF2;
    3: Result := HUSTR_TALKTOSELF3;
    4: Result := HUSTR_TALKTOSELF4;
  else
    Result := HUSTR_TALKTOSELF5;
  end;
{$IFEND}
end;

procedure TEngineHudEnvironment.PlayChatSound;
begin
{$IF DEFINED(DOOM)}
  if gamemode = commercial then
    TSoundRoutines.S_StartSound(nil, Ord(sfx_radio))
  else
    TSoundRoutines.S_StartSound(nil, Ord(sfx_tink));
{$ELSEIF DEFINED(STRIFE)}
  TSoundRoutines.S_StartSound(nil, Ord(sfx_radio));
{$ENDIF}
end;

procedure TEngineHudEnvironment.Echo(const AText: string);
begin
  TDelphiRoutines.printf('%s'#13#10, [AText]);
end;

end.
