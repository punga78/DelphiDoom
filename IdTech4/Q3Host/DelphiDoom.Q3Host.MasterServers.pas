{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the list of the servers of a master    }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): cl_main.c       }
{  (CL_GlobalServers_f, CL_ServersResponsePacket and the getserversResponse    }
{  branch of CL_ConnectionlessPacket). Copyright (C) 1999-2005 Id Software,    }
{  Inc. This unit is derived from the Quake III Arena source code and is       }
{  therefore available under the GNU General Public License, version 2 or (at  }
{  your option) any later version.                                             }
{                                                                              }
{******************************************************************************}
{$Q-}
{$R-}
unit DelphiDoom.Q3Host.MasterServers;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Q3Host.Client.Types, DelphiDoom.Q3Host.UiLanServers;

type
  /// <summary>Sends AText out of band to the master AMasterName, port APort (NET_OutOfBandPrint)</summary>
  TQ3MasterSend = reference to procedure(const AMasterName: string; APort: Word; const AText: AnsiString);

  /// <summary>
  ///   "globalservers" of Quake III 1.32: asks a master for its servers ("getservers protocol keywords") and puts the
  ///   ones of the answers (getserversResponse) in the lists of the menus. Byte for byte as the real cl_main.c
  ///   (Tools\Verifica\254\gsgen.c, Tests\Data\Q3Host\globalservers.golden.txt). Differences: the name of the master is
  ///   given (MASTER_SERVER_NAME in 1.32, a cvar of the program), the port is always PORT_MASTER as in 1.32; the bytes
  ///   after the end of the datagram, which the C reads from its buffer, are 0
  /// </summary>
  TQ3MasterServers = class
  public
    const
      /// <summary>MASTER_SERVER_NAME of qcommon.h</summary>
      DEFAULT_MASTER = 'master.quake3arena.com';
      /// <summary>PORT_MASTER</summary>
      PORT_MASTER = 27950;
  strict private
    const
      MAX_SERVERS_PER_PACKET = 256;
      RESPONSE = 'getserversResponse';
    var
      // not owned: its owner keeps it alive
      FLan: TQ3LanServers;
      FPrint: TProc<AnsiString>;
      FSend: TQ3MasterSend;
      FMasterName: string;
    class function ByteAt(const AData: TBytes; AIndex: Integer): Byte; static; inline;
    class function Atoi(const AText: AnsiString): Integer; static;
  public
    /// <summary>EArgumentNilException when something is missing</summary>
    constructor Create(const ALan: TQ3LanServers; const APrint: TProc<AnsiString>; const ASend: TQ3MasterSend);
    /// <summary>
    ///   CL_GlobalServers_f: AArguments are Cmd_Argv (the first is "globalservers"); ARestricted is fs_restrict (a
    ///   demo: the keyword "demo")
    /// </summary>
    procedure GlobalServers(const AArguments: TArray<AnsiString>; ARestricted: Boolean);
    /// <summary>
    ///   A datagram out of band (with its four 0xFF): False when it is not getserversResponse; otherwise
    ///   CL_ServersResponsePacket
    /// </summary>
    function TryResponse(const AData: TBytes): Boolean;
    /// <summary>The servers of an answer, as CL_ServersResponsePacket reads them (from the first byte of the datagram)</summary>
    class function ParseResponse(const AData: TBytes): TArray<TQ3ServerAddress>; static;
    /// <summary>"getservers" with the protocol and the keywords of the command</summary>
    class function Request(const AArguments: TArray<AnsiString>; ARestricted: Boolean): AnsiString; static;
    /// <summary>The master that is asked (DEFAULT_MASTER until it is given)</summary>
    property MasterName: string read FMasterName write FMasterName;
  end;

implementation

resourcestring
  SUsage = 'usage: globalservers <master# 0-1> <protocol> [keywords]'#10;
  SRequesting = 'Requesting servers from the master...'#10;
  SResponse = 'CL_ServersResponsePacket'#10;
  SParsed = '%d servers parsed (total %d)'#10;

constructor TQ3MasterServers.Create(const ALan: TQ3LanServers; const APrint: TProc<AnsiString>;
  const ASend: TQ3MasterSend);
begin
  inherited Create;
  if not Assigned(ALan) then
    raise EArgumentNilException.Create('ALan');
  if not Assigned(APrint) then
    raise EArgumentNilException.Create('APrint');
  if not Assigned(ASend) then
    raise EArgumentNilException.Create('ASend');
  FLan := ALan;
  FPrint := APrint;
  FSend := ASend;
  FMasterName := DEFAULT_MASTER;
end;

// the bytes past the end of the datagram are 0 (the C reads them from its buffer)
class function TQ3MasterServers.ByteAt(const AData: TBytes; AIndex: Integer): Byte;
begin
  if (AIndex >= 0) and (AIndex < Length(AData)) then
    Result := AData[AIndex]
  else
    Result := 0;
end;

// atoi: blanks, a sign and the digits that follow
class function TQ3MasterServers.Atoi(const AText: AnsiString): Integer;
var
  LIndex: Integer;
  LNegative: Boolean;
begin
  Result := 0;
  LIndex := 1;
  while (LIndex <= Length(AText)) and (AText[LIndex] in [#9..#13, ' ']) do
    Inc(LIndex);
  LNegative := (LIndex <= Length(AText)) and (AText[LIndex] = '-');
  if (LIndex <= Length(AText)) and (AText[LIndex] in ['+', '-']) then
    Inc(LIndex);
  while (LIndex <= Length(AText)) and (AText[LIndex] in ['0'..'9']) do
  begin
    Result := Result * 10 + Ord(AText[LIndex]) - Ord('0');
    Inc(LIndex);
  end;
  if LNegative then
    Result := -Result;
end;

class function TQ3MasterServers.Request(const AArguments: TArray<AnsiString>; ARestricted: Boolean): AnsiString;
var
  LIndex: Integer;
begin
  Result := 'getservers ';
  if Length(AArguments) > 2 then
    Result := Result + AArguments[2];
  // tack on keywords
  for LIndex := 3 to High(AArguments) do
    Result := Result + ' ' + AArguments[LIndex];
  // if we are a demo, automatically add a "demo" keyword
  if ARestricted then
    Result := Result + ' demo';
end;

procedure TQ3MasterServers.GlobalServers(const AArguments: TArray<AnsiString>; ARestricted: Boolean);
begin
  if Length(AArguments) < 3 then
  begin
    FPrint(AnsiString(SUsage));
    Exit;
  end;
  FPrint(AnsiString(SRequesting));
  // reset the list, waiting for response
  FLan.BeginMasterRequest(Atoi(AArguments[1]));
  FSend(FMasterName, PORT_MASTER, Request(AArguments, ARestricted));
end;

class function TQ3MasterServers.ParseResponse(const AData: TBytes): TArray<TQ3ServerAddress>;
var
  LPointer, LEnd, LCount: Integer;
  LAddress: TQ3ServerAddress;
  LByte: Byte;
begin
  SetLength(Result, MAX_SERVERS_PER_PACKET);
  LCount := 0;
  LPointer := 0;
  LEnd := Length(AData);
  while LPointer + 1 < LEnd do
  begin
    // advance to initial token
    repeat
      LByte := ByteAt(AData, LPointer);
      Inc(LPointer);
      if LByte = Ord('\') then
        Break;
    until LPointer >= LEnd;
    if LPointer >= LEnd - 6 then
      Break;
    // parse out ip
    LAddress.Ip[0] := ByteAt(AData, LPointer);
    LAddress.Ip[1] := ByteAt(AData, LPointer + 1);
    LAddress.Ip[2] := ByteAt(AData, LPointer + 2);
    LAddress.Ip[3] := ByteAt(AData, LPointer + 3);
    // parse out port
    LAddress.Port := (ByteAt(AData, LPointer + 4) shl 8) or ByteAt(AData, LPointer + 5);
    Inc(LPointer, 6);
    // syntax check
    if ByteAt(AData, LPointer) <> Ord('\') then
      Break;
    Result[LCount] := LAddress;
    Inc(LCount);
    if LCount >= MAX_SERVERS_PER_PACKET then
      Break;
    // parse out EOT
    if (ByteAt(AData, LPointer + 1) = Ord('E')) and (ByteAt(AData, LPointer + 2) = Ord('O')) and
      (ByteAt(AData, LPointer + 3) = Ord('T')) then
      Break;
  end;
  SetLength(Result, LCount);
end;

function TQ3MasterServers.TryResponse(const AData: TBytes): Boolean;
var
  LIndex, LTotal: Integer;
  LServers: TArray<TQ3ServerAddress>;
begin
  // Q_strncmp( c, "getserversResponse", 18 ) on the first word after the -1
  Result := Length(AData) >= 4 + Length(RESPONSE);
  if not Result then
    Exit;
  for LIndex := 0 to 3 do
    Result := Result and (AData[LIndex] = $FF);
  for LIndex := 1 to Length(RESPONSE) do
    Result := Result and (AData[3 + LIndex] = Ord(RESPONSE[LIndex]));
  if not Result then
    Exit;
  FPrint(AnsiString(SResponse));
  LServers := ParseResponse(AData);
  LTotal := FLan.AddMasterServers(LServers);
  FPrint(AnsiString(Format(SParsed, [Length(LServers), LTotal])));
end;

end.
