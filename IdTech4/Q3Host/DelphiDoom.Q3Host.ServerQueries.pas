{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - getinfo and getstatus                  }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): SVC_Info and    }
{  SVC_Status of sv_main.c. Copyright (C) 1999-2005 Id Software, Inc. This     }
{  unit is derived from the Quake III Arena source code and is therefore       }
{  available under the GNU General Public License, version 2 or (at your       }
{  option) any later version.                                                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.ServerQueries;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Q3Host.Server;

type
  /// <summary>
  ///   The answers to "getinfo" and "getstatus", the packets the browsers of the servers send. A single player
  ///   game does not answer. The pings are 0 unless the server calculates them (TQ3ServerSettings.CalcPings)
  /// </summary>
  TQ3ServerQueries = class sealed
  strict private
    class function IsSinglePlayer(const AServer: TQ3Server): Boolean; static;
    class function Number(AValue: Integer): AnsiString; static;
  public
    /// <summary>SVC_Info: the text of "infoResponse"; False: no answer</summary>
    class function Info(const AServer: TQ3Server; const AChallenge: AnsiString;
      out AText: AnsiString): Boolean; static;
    /// <summary>SVC_Status: the text of "statusResponse"; False: no answer</summary>
    class function Status(const AServer: TQ3Server; const AChallenge: AnsiString;
      out AText: AnsiString): Boolean; static;
  end;

implementation

uses
  DelphiDoom.Net.Q3.InfoString, DelphiDoom.Q3Host.ServerSnapshots;

const
  // GT_SINGLE_PLAYER
  GAMETYPE_SINGLE_PLAYER = 2;
  // MAX_MSGLEN less the room of the rest of the answer
  MAX_STATUS = 14000;

class function TQ3ServerQueries.Number(AValue: Integer): AnsiString;
begin
  Result := AnsiString(IntToStr(AValue));
end;

class function TQ3ServerQueries.IsSinglePlayer(const AServer: TQ3Server): Boolean;
begin
  Result := (AServer.CVarInteger('g_gametype') = GAMETYPE_SINGLE_PLAYER) or
    (AServer.CVarInteger('ui_singlePlayerActive') <> 0);
end;

class function TQ3ServerQueries.Info(const AServer: TQ3Server; const AChallenge: AnsiString;
  out AText: AnsiString): Boolean;
var
  LInfo, LGame: AnsiString;
  LIndex, LCount, LPrivate: Integer;
begin
  AText := '';
  Result := not IsSinglePlayer(AServer);
  if not Result then
    Exit;
  // the private slots are not counted
  LPrivate := AServer.CVarInteger('sv_privateClients');
  LCount := 0;
  for LIndex := LPrivate to AServer.ServerState.MaxClients - 1 do
    if AServer.ClientPhase[LIndex] >= TQ3ServerClientPhase.Connected then
      Inc(LCount);
  LInfo := '';
  TQ3InfoString.SetValueForKey(LInfo, 'challenge', AChallenge);
  TQ3InfoString.SetValueForKey(LInfo, 'protocol', Number(AServer.Protocol));
  TQ3InfoString.SetValueForKey(LInfo, 'hostname', AServer.CVarString('sv_hostname'));
  TQ3InfoString.SetValueForKey(LInfo, 'mapname', AServer.MapName);
  TQ3InfoString.SetValueForKey(LInfo, 'clients', Number(LCount));
  TQ3InfoString.SetValueForKey(LInfo, 'sv_maxclients', Number(AServer.ServerState.MaxClients - LPrivate));
  TQ3InfoString.SetValueForKey(LInfo, 'gametype', Number(AServer.CVarInteger('g_gametype')));
  TQ3InfoString.SetValueForKey(LInfo, 'pure', Number(AServer.CVarInteger('sv_pure')));
  if AServer.CVarInteger('sv_minPing') <> 0 then
    TQ3InfoString.SetValueForKey(LInfo, 'minPing', Number(AServer.CVarInteger('sv_minPing')));
  if AServer.CVarInteger('sv_maxPing') <> 0 then
    TQ3InfoString.SetValueForKey(LInfo, 'maxPing', Number(AServer.CVarInteger('sv_maxPing')));
  LGame := AServer.CVarString('fs_game');
  if LGame <> '' then
    TQ3InfoString.SetValueForKey(LInfo, 'game', LGame);
  AText := 'infoResponse'#10 + LInfo;
end;

class function TQ3ServerQueries.Status(const AServer: TQ3Server; const AChallenge: AnsiString;
  out AText: AnsiString): Boolean;
var
  LInfo, LPlayers, LPlayer: AnsiString;
  LIndex: Integer;
begin
  AText := '';
  Result := not IsSinglePlayer(AServer);
  if not Result then
    Exit;
  // the configstring 0 is Cvar_InfoString( CVAR_SERVERINFO )
  LInfo := AServer.ServerState.GetConfigstring(0);
  TQ3InfoString.SetValueForKey(LInfo, 'challenge', AChallenge);
  LPlayers := '';
  for LIndex := 0 to AServer.ServerState.MaxClients - 1 do
    if AServer.ClientPhase[LIndex] >= TQ3ServerClientPhase.Connected then
    begin
      LPlayer := Number(AServer.ClientScore(LIndex)) + ' ' + Number(AServer.ClientPing[LIndex]) + ' "' +
        AServer.ClientName(LIndex) + '"'#10;
      // cannot hold any more
      if Length(LPlayers) + Length(LPlayer) >= MAX_STATUS then
        Break;
      LPlayers := LPlayers + LPlayer;
    end;
  AText := 'statusResponse'#10 + LInfo + #10 + LPlayers;
end;

end.
