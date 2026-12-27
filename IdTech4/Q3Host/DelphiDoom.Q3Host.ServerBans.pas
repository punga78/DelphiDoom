{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the bans of an ioquake3 server         }
{                                                                              }
{  Port of SV_RehashBans_f, SV_WriteBans, SV_DelBanEntryFromList,              }
{  SV_ParseCIDRNotation, SV_AddBanToList, SV_DelBanFromList, SV_ListBans_f,    }
{  SV_FlushBans_f, SV_BanAddr_f, SV_ExceptAddr_f, SV_BanDel_f,                 }
{  SV_ExceptDel_f, SV_GetPlayerByNum (code/server/sv_ccmds.c), SV_IsBanned     }
{  (code/server/sv_client.c), NET_CompareBaseAdrMask and NET_AdrToString      }
{  (code/qcommon/net_ip.c) of ioquake3. Based on the ioquake3 source code      }
{  (https://ioquake3.org), itself based on the Quake III Arena GPL Source      }
{  Code. Copyright (C) 1999-2005 Id Software, Inc. and the ioquake3            }
{  contributors. This unit is derived from that source and is therefore        }
{  available under the GNU General Public License, version 2 or (at your       }
{  option) any later version.                                                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.ServerBans;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Console.Q3.Intf, DelphiDoom.Net.Q3.Types, DelphiDoom.Net.Q3.AddressEx.Types,
  DelphiDoom.Q3Host.Intf, DelphiDoom.Q3Host.ServerAdmin.Intf, DelphiDoom.Q3Host.ServerBans.Intf;

type
  /// <summary>What the bans read and call</summary>
  TQ3ServerBansSettings = record
    /// <summary>com_sv_running, sv_maxclients and the slots (SV_GetPlayerByNum); may be nil (SetServer)</summary>
    Server: IQ3ServerAdmin;
    /// <summary>The arguments of the command that runs (Cmd_Argc, Cmd_Argv)</summary>
    Arguments: IQ3CommandArguments;
    /// <summary>Com_Printf</summary>
    Print: IQ3HostConsole;
    /// <summary>The ban file; nil: nothing is read or written</summary>
    Files: IQ3BanFile;
    /// <summary>sv_banFile ("serverbans.dat"; empty: no file)</summary>
    BanFileName: TFunc<AnsiString>;
    /// <summary>FS_GetCurrentGameDir</summary>
    GameFolder: TFunc<AnsiString>;
    /// <summary>net_enabled, the families an address may be (3 when nil)</summary>
    NetEnabled: TFunc<Integer>;
    /// <summary>netchan.remoteAddress of a slot as an address with IPv6; nil: IPv4 and loopback only</summary>
    PeerAddress: TQ3PeerAddressOf;
  end;

  /// <summary>
  ///   The bans and the exceptions of a server of ioquake3, byte for byte as the real C
  ///   (Tools\Verifica\295\bansgen.c, Tests\Data\Q3Host\bans.golden.txt): the commands rehashbans, listbans,
  ///   banaddr, exceptaddr, bandel, exceptdel and flushbans, the ban file "game folder/sv_banFile" ("0|1 address
  ///   subnet" per line), and the check of SV_DirectConnect. Kept defects of the C: a line whose address does not
  ///   parse still takes a place (NA_BAD, with the subnet and the flag of the entry that was there), the last line
  ///   without a newline is lost, the flag of a line is its first character and the address starts two characters
  ///   later, a file shorter than 2 bytes is no file; NET_AdrToString of an NA_BAD address is the text printed last.
  ///   Differences, declared: names are not resolved (numbers only: the C would ask the name server), the text of a
  ///   failed resolution is always "No such host is known.", and the "text printed last" is the last of this object
  /// </summary>
  // stile-ok: S05 record dei parametri usato solo da questa classe
  TQ3ServerBans = class(TInterfacedObject, IQ3BanCheck)
  public
    const
      /// <summary>SERVER_MAXBANS</summary>
      MAX_BANS = 1024;
  strict private
    type
      TBan = record
        Address: TQ3NetAddressEx;
        Subnet: Integer;
        IsException: Boolean;
      end;
    var
      FSettings: TQ3ServerBansSettings;
      FBans: array[0..MAX_BANS - 1] of TBan;
      FCount: Integer;
      // the static buffer of NET_AdrToString
      FLastText: AnsiString;
    procedure Print(const AText: AnsiString);
    function IsRunning: Boolean;
    function AddressText(const AAddress: TQ3NetAddressEx): AnsiString;
    function SameBaseMask(const AAddress, AOther: TQ3NetAddressEx; ANetmask: Integer): Boolean;
    function SystemResolve(const AHost: AnsiString; AFamily: TQ3NetAddressExType;
      out AAddress: TQ3NetAddressEx): Boolean;
    function StringToAddress(const AText: AnsiString; out AAddress: TQ3NetAddressEx): Boolean;
    function ParseCidr(var AText: AnsiString; out AAddress: TQ3NetAddressEx; out AMask: Integer): Boolean;
    function PlayerByNumber(out ASlot: Integer): Boolean;
    function AddressOf(const AAddress: TQ3NetAddress; out AFull: TQ3NetAddressEx): Boolean;
    function FilePath(out APath: AnsiString): Boolean;
    function IsBannedAs(const AFrom: TQ3NetAddressEx; AException: Boolean): Boolean;
    procedure DeleteEntry(AIndex: Integer);
    procedure WriteBans;
    procedure AddBan(AException: Boolean);
    procedure DeleteBan(AException: Boolean);
  public
    /// <summary>EArgumentNilException without the arguments or the print; the server may come later</summary>
    constructor Create(const ASettings: TQ3ServerBansSettings);
    /// <summary>
    ///   The server of the commands: the bans stay when the program makes a new server ("killserver", the list of
    ///   the C is a global of the process). nil: the server does not run
    /// </summary>
    procedure SetServer(const AServer: IQ3ServerAdmin);
    /// <summary>"rehashbans": SV_RehashBans_f, the list read again from the file</summary>
    procedure RehashBans;
    /// <summary>"listbans"</summary>
    procedure ListBans;
    /// <summary>"banaddr (ip[/subnet] | clientnum [subnet])"</summary>
    procedure BanAddress;
    /// <summary>"exceptaddr (ip[/subnet] | clientnum [subnet])"</summary>
    procedure ExceptAddress;
    /// <summary>"bandel (ip[/subnet] | num)"</summary>
    procedure BanDelete;
    /// <summary>"exceptdel (ip[/subnet] | num)"</summary>
    procedure ExceptDelete;
    /// <summary>"flushbans"</summary>
    procedure FlushBans;
    /// <summary>IQ3BanCheck.IsBanned (SV_IsBanned( from, qfalse ))</summary>
    function IsBanned(const AFrom: TQ3NetAddress): Boolean; overload;
    /// <summary>SV_IsBanned( from, qfalse ) on an address with IPv6</summary>
    function IsBanned(const AFrom: TQ3NetAddressEx): Boolean; overload;
    /// <summary>serverBansCount</summary>
    function Count: Integer;
    /// <summary>One entry (0 to Count - 1): its address, subnet and flag</summary>
    procedure Entry(AIndex: Integer; out AAddress: TQ3NetAddressEx; out ASubnet: Integer; out AException: Boolean);
    /// <summary>NET_AdrToString of an entry, with the static buffer of the C</summary>
    function EntryText(AIndex: Integer): AnsiString;
  end;

implementation

uses
  DelphiDoom.Q3Host.ServerSnapshots, DelphiDoom.Q3Host.NetAddressEx, DelphiDoom.Q3Host.NetStringToAdr;

const
  // sizeof( filepath ) - 1 and sizeof( writebuf ) - 1
  MAX_PATH_LENGTH = 63;
  MAX_LINE_LENGTH = 127;
  NET_ENABLEV4 = $01;
  NET_ENABLEV6 = $02;
  NET_PRIOV6 = $04;
  SNotRunning: AnsiString = 'Server is not running.'#10;
  SNoPlayer: AnsiString = 'No player specified.'#10;
  SBadSlotNumber = 'Bad slot number: %s'#10;
  SBadClientSlot = 'Bad client slot: %d'#10;
  SNotActive = 'Client %d is not active'#10;
  SAddUsage = 'Usage: %s (ip[/subnet] | clientnum [subnet])'#10;
  SDeleteUsage = 'Usage: %s (ip[/subnet] | num)'#10;
  STooMany: AnsiString = 'Error: Maximum number of bans/exceptions exceeded.'#10;
  SInvalidAddress = 'Error: Invalid address %s'#10;
  SNoPlayerNumber = 'Error: Playernum %s does not exist.'#10;
  SInternetOnly: AnsiString = 'Error: Can ban players connected via the internet only.'#10;
  SSupersedes = 'Error: %s %s/%d supersedes %s %s/%d'#10;
  SSupersedesExisting = 'Error: %s %s/%d supersedes already existing %s %s/%d'#10;
  SAdded = 'Added %s: %s/%d'#10;
  SDeleting = 'Deleting %s %s/%d'#10;
  SBadNumber: AnsiString = 'Error: Invalid ban number given'#10;
  SBanLine = 'Ban #%d: %s/%d'#10;
  SExceptLine = 'Except #%d: %s/%d'#10;
  SFlushed: AnsiString = 'All bans and exceptions have been deleted.'#10;
  SBadType: AnsiString = 'NET_CompareBaseAdr: bad address type'#10;
  SResolveError = 'Sys_StringToSockaddr: Error resolving %s: %s'#10;
  SNoSuchHost = 'No such host is known.';
  SNoRequiredType = 'Sys_StringToSockaddr: Error resolving %s: No address of required type found.'#10;

// the first zero byte of a C string, or the end
function CString(const AData: TBytes; AStart: Integer): AnsiString;
var
  LEnd: Integer;
begin
  LEnd := AStart;
  while (LEnd < Length(AData)) and (AData[LEnd] <> 0) do
    Inc(LEnd);
  SetLength(Result, LEnd - AStart);
  if LEnd > AStart then
    Move(AData[AStart], Result[1], LEnd - AStart);
end;

// four decimal numbers up to 255: the numeric IPv4 of getaddrinfo
function TryParseIpv4(const AText: AnsiString; out AAddress: TQ3NetAddressEx): Boolean;
var
  LParts: TArray<string>;
  LIndex, LValue: Integer;
  LPart: string;
  LChar: Char;
begin
  AAddress := TQ3NetAddressesEx.OfType(naxIp);
  LParts := string(AText).Split(['.']);
  if Length(LParts) <> 4 then
    Exit(False);
  for LIndex := 0 to 3 do
  begin
    LPart := LParts[LIndex];
    if (LPart = '') or (Length(LPart) > 3) then
      Exit(False);
    for LChar in LPart do
      if not CharInSet(LChar, ['0'..'9']) then
        Exit(False);
    LValue := StrToInt(LPart);
    if LValue > 255 then
      Exit(False);
    AAddress.Ip[LIndex] := Byte(LValue);
  end;
  Result := True;
end;

constructor TQ3ServerBans.Create(const ASettings: TQ3ServerBansSettings);
begin
  inherited Create;
  if not Assigned(ASettings.Arguments) then
    raise EArgumentNilException.Create('ASettings.Arguments');
  if not Assigned(ASettings.Print) then
    raise EArgumentNilException.Create('ASettings.Print');
  FSettings := ASettings;
end;

procedure TQ3ServerBans.Print(const AText: AnsiString);
begin
  FSettings.Print.Print(AText);
end;

// com_sv_running; without a server nothing runs
function TQ3ServerBans.IsRunning: Boolean;
begin
  Result := Assigned(FSettings.Server) and FSettings.Server.IsRunning;
end;

procedure TQ3ServerBans.SetServer(const AServer: IQ3ServerAdmin);
begin
  FSettings.Server := AServer;
end;

function TQ3ServerBans.Count: Integer;
begin
  Result := FCount;
end;

procedure TQ3ServerBans.Entry(AIndex: Integer; out AAddress: TQ3NetAddressEx; out ASubnet: Integer;
  out AException: Boolean);
begin
  AAddress := FBans[AIndex].Address;
  ASubnet := FBans[AIndex].Subnet;
  AException := FBans[AIndex].IsException;
end;

function TQ3ServerBans.EntryText(AIndex: Integer): AnsiString;
begin
  Result := AddressText(FBans[AIndex].Address);
end;

// NET_AdrToString: an address of another type leaves the static buffer as it was
function TQ3ServerBans.AddressText(const AAddress: TQ3NetAddressEx): AnsiString;
begin
  case TQ3NetAddressesEx.TypeOf(AAddress) of
    naxLoopback, naxBot, naxIp, naxIp6:
      FLastText := TQ3NetAddressesEx.BaseToText(AAddress);
  end;
  Result := FLastText;
end;

// NET_CompareBaseAdrMask: without the port (and without the scope), up to the bit number given in ANetmask
function TQ3ServerBans.SameBaseMask(const AAddress, AOther: TQ3NetAddressEx; ANetmask: Integer): Boolean;
var
  LBytes, LOther: PByteArray;
  LNetmask, LCurrentByte: Integer;
  LMask: Byte;
begin
  if AAddress.AddressType <> AOther.AddressType then
    Exit(False);
  LNetmask := ANetmask;
  case TQ3NetAddressesEx.TypeOf(AAddress) of
    naxLoopback:
      Exit(True);
    naxIp:
      begin
        LBytes := @AAddress.Ip[0];
        LOther := @AOther.Ip[0];
        if (LNetmask < 0) or (LNetmask > 32) then
          LNetmask := 32;
      end;
    naxIp6:
      begin
        LBytes := @AAddress.Ip6[0];
        LOther := @AOther.Ip6[0];
        if (LNetmask < 0) or (LNetmask > 128) then
          LNetmask := 128;
      end;
  else
    Print(SBadType);
    Exit(False);
  end;
  LCurrentByte := LNetmask shr 3;
  if (LCurrentByte > 0) and not CompareMem(LBytes, LOther, LCurrentByte) then
    Exit(False);
  LNetmask := LNetmask and 7;
  if LNetmask = 0 then
    Exit(True);
  LMask := Byte(((1 shl LNetmask) - 1) shl (8 - LNetmask));
  Result := (LBytes[LCurrentByte] and LMask) = (LOther[LCurrentByte] and LMask);
end;

// Sys_StringToAdr on numbers only: getaddrinfo, then the family that net_enabled prefers for NA_UNSPEC
function TQ3ServerBans.SystemResolve(const AHost: AnsiString; AFamily: TQ3NetAddressExType;
  out AAddress: TQ3NetAddressEx): Boolean;
var
  LNetEnabled: Integer;
  LIs4, LIs6: Boolean;
  LAddress4, LAddress6: TQ3NetAddressEx;
begin
  AAddress := TQ3NetAddressesEx.OfType(naxBad);
  LIs4 := (AFamily <> naxIp6) and TryParseIpv4(AHost, LAddress4);
  LIs6 := (AFamily <> naxIp) and (Pos(AnsiChar(':'), AHost) > 0) and TQ3NetAddressesEx.TryParse(AHost, LAddress6) and
    (TQ3NetAddressesEx.TypeOf(LAddress6) = naxIp6);
  if not LIs4 and not LIs6 then
  begin
    Print(AnsiString(Format(SResolveError, [string(AHost), SNoSuchHost])));
    Exit(False);
  end;
  if AFamily = naxUnspec then
  begin
    if Assigned(FSettings.NetEnabled) then
      LNetEnabled := FSettings.NetEnabled()
    else
      LNetEnabled := NET_ENABLEV4 or NET_ENABLEV6;
    LIs4 := LIs4 and (LNetEnabled and NET_ENABLEV4 <> 0);
    LIs6 := LIs6 and (LNetEnabled and NET_ENABLEV6 <> 0);
    if not LIs4 and not LIs6 then
    begin
      Print(AnsiString(Format(SNoRequiredType, [string(AHost)])));
      Exit(False);
    end;
  end;
  // a number is of one family only: the preference (NET_PRIOV6) never has two to choose from
  if LIs4 then
    AAddress := LAddress4
  else
    AAddress := LAddress6;
  Result := True;
end;

// NET_StringToAdr( text, NA_UNSPEC )
function TQ3ServerBans.StringToAddress(const AText: AnsiString; out AAddress: TQ3NetAddressEx): Boolean;
begin
  Result := TQ3NetStringToAdr.Resolve(AText, naxUnspec, SystemResolve, AAddress) <> TQ3NetStringToAdr.NOT_FOUND;
end;

// SV_ParseCIDRNotation: True on an error; the text is cut at the '/', as the C writes a NUL there
function TQ3ServerBans.ParseCidr(var AText: AnsiString; out AAddress: TQ3NetAddressEx; out AMask: Integer): Boolean;
var
  LSlash: Integer;
  LSuffix: AnsiString;
begin
  AMask := 0;
  LSlash := Pos(AnsiChar('/'), AText);
  LSuffix := '';
  if LSlash > 0 then
  begin
    LSuffix := Copy(AText, LSlash + 1, MaxInt);
    AText := Copy(AText, 1, LSlash - 1);
  end;
  if not StringToAddress(AText, AAddress) then
    Exit(True);
  if LSlash > 0 then
  begin
    AMask := TQ3NetStringToAdr.CAtoi(LSuffix);
    if TQ3NetAddressesEx.TypeOf(AAddress) = naxIp then
    begin
      if (AMask < 1) or (AMask > 32) then
        AMask := 32;
    end
    else if (AMask < 1) or (AMask > 128) then
      AMask := 128;
  end
  else if TQ3NetAddressesEx.TypeOf(AAddress) = naxIp then
    AMask := 32
  else
    AMask := 128;
  Result := False;
end;

// SV_GetPlayerByNum
function TQ3ServerBans.PlayerByNumber(out ASlot: Integer): Boolean;
var
  LText: AnsiString;
  LIndex: Integer;
begin
  ASlot := -1;
  // make sure server is running
  if not IsRunning then
    Exit(False);
  if FSettings.Arguments.Count < 2 then
  begin
    Print(SNoPlayer);
    Exit(False);
  end;
  LText := FSettings.Arguments.Argv(1);
  for LIndex := 1 to Length(LText) do
    if not (LText[LIndex] in ['0'..'9']) then
    begin
      Print(AnsiString(Format(SBadSlotNumber, [string(LText)])));
      Exit(False);
    end;
  ASlot := TQ3NetStringToAdr.CAtoi(LText);
  if (ASlot < 0) or (ASlot >= FSettings.Server.MaxClients) then
  begin
    Print(AnsiString(Format(SBadClientSlot, [ASlot])));
    Exit(False);
  end;
  Result := FSettings.Server.Client(ASlot).Phase <> TQ3ServerClientPhase.Free;
  if not Result then
    Print(AnsiString(Format(SNotActive, [ASlot])));
end;

// netchan.remoteAddress with IPv6
function TQ3ServerBans.AddressOf(const AAddress: TQ3NetAddress; out AFull: TQ3NetAddressEx): Boolean;
begin
  case AAddress.AddressType of
    Ord(natIp):
      begin
        AFull := TQ3NetAddressesEx.OfType(naxIp);
        Move(AAddress.Ip[0], AFull.Ip[0], SizeOf(AFull.Ip));
        AFull.Port := Swap(AAddress.Port);
        Result := True;
      end;
    Ord(natLoopback):
      begin
        AFull := TQ3NetAddressesEx.OfType(naxLoopback);
        Result := True;
      end;
    Ord(natBot):
      begin
        AFull := TQ3NetAddressesEx.OfType(naxBot);
        Result := True;
      end;
  else
    AFull := TQ3NetAddressesEx.OfType(naxBad);
    Result := Assigned(FSettings.PeerAddress) and FSettings.PeerAddress(AAddress, AFull);
  end;
end;

// Com_sprintf( filepath, sizeof(filepath), "%s/%s", FS_GetCurrentGameDir(), sv_banFile->string )
function TQ3ServerBans.FilePath(out APath: AnsiString): Boolean;
var
  LName, LFolder: AnsiString;
begin
  APath := '';
  LName := '';
  if Assigned(FSettings.BanFileName) then
    LName := FSettings.BanFileName();
  Result := LName <> '';
  if not Result then
    Exit;
  LFolder := '';
  if Assigned(FSettings.GameFolder) then
    LFolder := FSettings.GameFolder();
  APath := Copy(LFolder + '/' + LName, 1, MAX_PATH_LENGTH);
end;

procedure TQ3ServerBans.RehashBans;
var
  LPath, LAddressText: AnsiString;
  LData: TBytes;
  LIndex, LEnd, LCurrent, LMask, LNewline: Integer;
  LAddress: TQ3NetAddressEx;
begin
  FCount := 0;
  if not FilePath(LPath) or not Assigned(FSettings.Files) or not FSettings.Files.Read(LPath, LData) then
    Exit;
  // Don't bother if file is too short.
  if Length(LData) < 2 then
    Exit;
  LEnd := Length(LData);
  LCurrent := 0;
  LIndex := 0;
  while (LIndex < MAX_BANS) and (LCurrent + 2 < LEnd) do
  begin
    // find the end of the address string
    LMask := LCurrent + 2;
    while (LMask < LEnd) and (LData[LMask] <> Ord(' ')) do
      Inc(LMask);
    if LMask + 1 >= LEnd then
      Break;
    LData[LMask] := 0;
    Inc(LMask);
    // find the end of the subnet specifier
    LNewline := LMask;
    while (LNewline < LEnd) and (LData[LNewline] <> 10) do
      Inc(LNewline);
    if LNewline >= LEnd then
      Break;
    LData[LNewline] := 0;
    LAddressText := CString(LData, LCurrent + 2);
    // NET_StringToAdr writes NA_BAD in the entry when it fails: subnet and flag stay those of before
    if StringToAddress(LAddressText, LAddress) then
    begin
      FBans[LIndex].Address := LAddress;
      FBans[LIndex].IsException := LData[LCurrent] <> Ord('0');
      FBans[LIndex].Subnet := TQ3NetStringToAdr.CAtoi(CString(LData, LMask));
      if (TQ3NetAddressesEx.TypeOf(LAddress) = naxIp) and
        ((FBans[LIndex].Subnet < 1) or (FBans[LIndex].Subnet > 32)) then
        FBans[LIndex].Subnet := 32
      else if (TQ3NetAddressesEx.TypeOf(LAddress) = naxIp6) and
        ((FBans[LIndex].Subnet < 1) or (FBans[LIndex].Subnet > 128)) then
        FBans[LIndex].Subnet := 128;
    end
    else
      FBans[LIndex].Address := TQ3NetAddressesEx.OfType(naxBad);
    LCurrent := LNewline + 1;
    Inc(LIndex);
  end;
  FCount := LIndex;
end;

// SV_WriteBans
procedure TQ3ServerBans.WriteBans;
var
  LPath, LText, LLine: AnsiString;
  LIndex: Integer;
  LData: TBytes;
begin
  if not FilePath(LPath) or not Assigned(FSettings.Files) then
    Exit;
  LText := '';
  for LIndex := 0 to FCount - 1 do
  begin
    LLine := AnsiString(Format('%d %s %d'#10, [Ord(FBans[LIndex].IsException),
      string(AddressText(FBans[LIndex].Address)), FBans[LIndex].Subnet]));
    LText := LText + Copy(LLine, 1, MAX_LINE_LENGTH);
  end;
  SetLength(LData, Length(LText));
  if LText <> '' then
    Move(LText[1], LData[0], Length(LText));
  FSettings.Files.Write(LPath, LData);
end;

// SV_DelBanEntryFromList
procedure TQ3ServerBans.DeleteEntry(AIndex: Integer);
var
  LIndex: Integer;
begin
  if AIndex = FCount - 1 then
    Dec(FCount)
  else if AIndex < MAX_BANS - 1 then
  begin
    for LIndex := AIndex to FCount - 2 do
      FBans[LIndex] := FBans[LIndex + 1];
    Dec(FCount);
  end;
end;

// SV_AddBanToList
procedure TQ3ServerBans.AddBan(AException: Boolean);
const
  KINDS: array[Boolean] of string = ('ban', 'exception');
  TITLES: array[Boolean] of string = ('Ban', 'Exception');
  ADDED: array[Boolean] of string = ('ban', 'ban exception');
var
  LText, LOtherText: AnsiString;
  LAddress: TQ3NetAddressEx;
  LIndex, LMask, LSlot: Integer;
  LBan: TBan;
begin
  // make sure server is running
  if not IsRunning then
  begin
    Print(SNotRunning);
    Exit;
  end;
  if (FSettings.Arguments.Count < 2) or (FSettings.Arguments.Count > 3) then
  begin
    Print(AnsiString(Format(SAddUsage, [string(FSettings.Arguments.Argv(0))])));
    Exit;
  end;
  if FCount >= MAX_BANS then
  begin
    Print(STooMany);
    Exit;
  end;
  LText := FSettings.Arguments.Argv(1);
  if (Pos(AnsiChar('.'), LText) > 0) or (Pos(AnsiChar(':'), LText) > 0) then
  begin
    // This is an ip address, not a client num.
    if ParseCidr(LText, LAddress, LMask) then
    begin
      Print(AnsiString(Format(SInvalidAddress, [string(LText)])));
      Exit;
    end;
  end
  else
  begin
    if not PlayerByNumber(LSlot) or not AddressOf(FSettings.Server.Client(LSlot).Address, LAddress) then
    begin
      Print(AnsiString(Format(SNoPlayerNumber, [string(FSettings.Arguments.Argv(1))])));
      Exit;
    end;
    if FSettings.Arguments.Count = 3 then
    begin
      LMask := TQ3NetStringToAdr.CAtoi(FSettings.Arguments.Argv(2));
      if TQ3NetAddressesEx.TypeOf(LAddress) = naxIp then
      begin
        if (LMask < 1) or (LMask > 32) then
          LMask := 32;
      end
      else if (LMask < 1) or (LMask > 128) then
        LMask := 128;
    end
    else if TQ3NetAddressesEx.TypeOf(LAddress) = naxIp6 then
      LMask := 128
    else
      LMask := 32;
  end;
  if not (TQ3NetAddressesEx.TypeOf(LAddress) in [naxIp, naxIp6]) then
  begin
    Print(SInternetOnly);
    Exit;
  end;
  // first check whether a conflicting ban exists that would supersede the new one.
  for LIndex := 0 to FCount - 1 do
  begin
    LBan := FBans[LIndex];
    if (LBan.Subnet <= LMask) and (LBan.IsException or not AException) and
      SameBaseMask(LBan.Address, LAddress, LBan.Subnet) then
    begin
      LOtherText := AddressText(LAddress);
      Print(AnsiString(Format(SSupersedes, [TITLES[LBan.IsException], string(AddressText(LBan.Address)),
        LBan.Subnet, KINDS[AException], string(LOtherText), LMask])));
      Exit;
    end;
    if (LBan.Subnet >= LMask) and not LBan.IsException and AException and
      SameBaseMask(LBan.Address, LAddress, LMask) then
    begin
      LOtherText := AddressText(LBan.Address);
      Print(AnsiString(Format(SSupersedesExisting, [TITLES[AException], string(AddressText(LAddress)), LMask,
        KINDS[LBan.IsException], string(LOtherText), LBan.Subnet])));
      Exit;
    end;
  end;
  // now delete bans that are superseded by the new one
  LIndex := 0;
  while LIndex < FCount do
  begin
    LBan := FBans[LIndex];
    if (LBan.Subnet > LMask) and (not LBan.IsException or AException) and
      SameBaseMask(LBan.Address, LAddress, LMask) then
      DeleteEntry(LIndex)
    else
      Inc(LIndex);
  end;
  FBans[FCount].Address := LAddress;
  FBans[FCount].Subnet := LMask;
  FBans[FCount].IsException := AException;
  Inc(FCount);
  WriteBans;
  Print(AnsiString(Format(SAdded, [ADDED[AException], string(AddressText(LAddress)), LMask])));
end;

// SV_DelBanFromList
procedure TQ3ServerBans.DeleteBan(AException: Boolean);
const
  KINDS: array[Boolean] of string = ('ban', 'exception');
var
  LText: AnsiString;
  LAddress: TQ3NetAddressEx;
  LIndex, LMask, LCount, LNumber: Integer;
begin
  // make sure server is running
  if not IsRunning then
  begin
    Print(SNotRunning);
    Exit;
  end;
  if FSettings.Arguments.Count <> 2 then
  begin
    Print(AnsiString(Format(SDeleteUsage, [string(FSettings.Arguments.Argv(0))])));
    Exit;
  end;
  LText := FSettings.Arguments.Argv(1);
  if (Pos(AnsiChar('.'), LText) > 0) or (Pos(AnsiChar(':'), LText) > 0) then
  begin
    if ParseCidr(LText, LAddress, LMask) then
    begin
      Print(AnsiString(Format(SInvalidAddress, [string(LText)])));
      Exit;
    end;
    LIndex := 0;
    while LIndex < FCount do
      if (FBans[LIndex].IsException = AException) and (FBans[LIndex].Subnet >= LMask) and
        SameBaseMask(FBans[LIndex].Address, LAddress, LMask) then
      begin
        Print(AnsiString(Format(SDeleting, [KINDS[AException], string(AddressText(FBans[LIndex].Address)),
          FBans[LIndex].Subnet])));
        DeleteEntry(LIndex);
      end
      else
        Inc(LIndex);
  end
  else
  begin
    LNumber := TQ3NetStringToAdr.CAtoi(LText);
    if (LNumber < 1) or (LNumber > FCount) then
    begin
      Print(SBadNumber);
      Exit;
    end;
    LCount := 0;
    for LIndex := 0 to FCount - 1 do
      if FBans[LIndex].IsException = AException then
      begin
        Inc(LCount);
        if LCount = LNumber then
        begin
          Print(AnsiString(Format(SDeleting, [KINDS[AException], string(AddressText(FBans[LIndex].Address)),
            FBans[LIndex].Subnet])));
          DeleteEntry(LIndex);
          Break;
        end;
      end;
  end;
  WriteBans;
end;

procedure TQ3ServerBans.ListBans;
var
  LIndex, LCount: Integer;
begin
  // make sure server is running
  if not IsRunning then
  begin
    Print(SNotRunning);
    Exit;
  end;
  // List all bans
  LCount := 0;
  for LIndex := 0 to FCount - 1 do
    if not FBans[LIndex].IsException then
    begin
      Inc(LCount);
      Print(AnsiString(Format(SBanLine, [LCount, string(AddressText(FBans[LIndex].Address)),
        FBans[LIndex].Subnet])));
    end;
  // List all exceptions
  LCount := 0;
  for LIndex := 0 to FCount - 1 do
    if FBans[LIndex].IsException then
    begin
      Inc(LCount);
      Print(AnsiString(Format(SExceptLine, [LCount, string(AddressText(FBans[LIndex].Address)),
        FBans[LIndex].Subnet])));
    end;
end;

procedure TQ3ServerBans.FlushBans;
begin
  // make sure server is running
  if not IsRunning then
  begin
    Print(SNotRunning);
    Exit;
  end;
  FCount := 0;
  // empty the ban file.
  WriteBans;
  Print(SFlushed);
end;

procedure TQ3ServerBans.BanAddress;
begin
  AddBan(False);
end;

procedure TQ3ServerBans.ExceptAddress;
begin
  AddBan(True);
end;

procedure TQ3ServerBans.BanDelete;
begin
  DeleteBan(False);
end;

procedure TQ3ServerBans.ExceptDelete;
begin
  DeleteBan(True);
end;

// SV_IsBanned
function TQ3ServerBans.IsBannedAs(const AFrom: TQ3NetAddressEx; AException: Boolean): Boolean;
var
  LIndex: Integer;
begin
  // If this is a query for a ban, first check whether the client is excepted
  if not AException and IsBannedAs(AFrom, True) then
    Exit(False);
  for LIndex := 0 to FCount - 1 do
    if (FBans[LIndex].IsException = AException) and
      SameBaseMask(FBans[LIndex].Address, AFrom, FBans[LIndex].Subnet) then
      Exit(True);
  Result := False;
end;

function TQ3ServerBans.IsBanned(const AFrom: TQ3NetAddressEx): Boolean;
begin
  Result := IsBannedAs(AFrom, False);
end;

function TQ3ServerBans.IsBanned(const AFrom: TQ3NetAddress): Boolean;
var
  LFull: TQ3NetAddressEx;
begin
  // a peer no longer known is NA_BAD: no ban has that type
  if not AddressOf(AFrom, LFull) then
    LFull := TQ3NetAddressesEx.OfType(naxBad);
  Result := IsBannedAs(LFull, False);
end;

end.
