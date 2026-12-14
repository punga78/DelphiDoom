{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the ping of a client of the server     }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): the             }
{  messageSent and messageAcked of clientSnapshot_t (sv_snapshot.c,            }
{  sv_client.c) and SV_CalcPings (sv_main.c). Copyright (C) 1999-2005 Id       }
{  Software, Inc. This unit is derived from the Quake III Arena source code    }
{  and is therefore available under the GNU General Public License, version 2  }
{  or (at your option) any later version.                                      }
{                                                                              }
{******************************************************************************}
{$Q-}
{$R-}
unit DelphiDoom.Q3Host.PingHistory;
{$I DelphiDoom.Q3Host.inc}

// Overflow and range checks are off: the times are 32 bit ints of the C.

interface

uses
  DelphiDoom.Net.Q3.Types;

type
  /// <summary>
  ///   When the last PACKET_BACKUP messages to a client left and when it said it got them; a record that starts
  ///   from zero has no message
  /// </summary>
  TQ3PingHistory = record
  public
    const
      /// <summary>The ping of a client that acknowledged nothing, and the largest one</summary>
      NO_PING = 999;
  strict private
    FSent: array[0..Q3_PACKET_BACKUP - 1] of Integer;
    FAcked: array[0..Q3_PACKET_BACKUP - 1] of Integer;
  public
    /// <summary>SV_SendMessageToClient: the message of this sequence leaves now</summary>
    procedure MessageSent(ASequence, ATime: Integer);
    /// <summary>
    ///   SV_UserMove: a packet of the client says it got this message. As in the C every packet writes the time
    ///   again, so a client that sends faster than the server answers shows a larger ping
    /// </summary>
    procedure MessageAcknowledged(ASequence, ATime: Integer);
    /// <summary>SV_CalcPings: the mean of the acknowledged messages, NO_PING when there is none</summary>
    function Average: Integer;
  end;

implementation

procedure TQ3PingHistory.MessageSent(ASequence, ATime: Integer);
begin
  FSent[ASequence and (Q3_PACKET_BACKUP - 1)] := ATime;
  FAcked[ASequence and (Q3_PACKET_BACKUP - 1)] := -1;
end;

procedure TQ3PingHistory.MessageAcknowledged(ASequence, ATime: Integer);
begin
  FAcked[ASequence and (Q3_PACKET_BACKUP - 1)] := ATime;
end;

function TQ3PingHistory.Average: Integer;
var
  LIndex, LTotal, LCount: Integer;
begin
  LTotal := 0;
  LCount := 0;
  for LIndex := 0 to Q3_PACKET_BACKUP - 1 do
    if FAcked[LIndex] > 0 then
    begin
      Inc(LTotal, FAcked[LIndex] - FSent[LIndex]);
      Inc(LCount);
    end;
  if LCount = 0 then
    Exit(NO_PING);
  Result := LTotal div LCount;
  if Result > NO_PING then
    Result := NO_PING;
end;

end.
