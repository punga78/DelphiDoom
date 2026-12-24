{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - "rcon" and the operator   }
{  commands: the cases of Tests\Data\Q3Host\admin.cases.txt against the        }
{  answers of the real sv_main.c, sv_ccmds.c and common.c                      }
{  (Tools\Verifica\254\admingen.c)                                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.AdminParity;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Classes, DelphiDoom.Console.Q3.Factory, DelphiDoom.Net.Q3.Types,
  DelphiDoom.Q3Host.Intf, DelphiDoom.Q3Host.PrintRedirect.Intf, DelphiDoom.Q3Host.RemoteConsole,
  DelphiDoom.Q3Host.RemoteConsole.Intf, DelphiDoom.Q3Host.ServerAdmin.Intf, DelphiDoom.Q3Host.OperatorCommands;

type
  /// <summary>Writes what the C oracle writes: one line for every print, drop, command and datagram</summary>
  TQ3AdminScript = class(TInterfacedObject, IQ3HostConsole, IQ3ServerAdmin)
  strict private
    FOutput: TStringList;
  public
    Redirect: IQ3PrintRedirect;
    Running: Boolean;
    MapText: AnsiString;
    Slots: Integer;
    Now: Integer;
    Clients: array[0..63] of TQ3AdminClient;
    ServerInfoText, SystemInfoText: AnsiString;
    /// <summary>The lines go to AOutput</summary>
    constructor Create(const AOutput: TStringList);
    /// <summary>One line with the non printable characters written as the oracle does</summary>
    procedure Escaped(const APrefix: string; const AText: AnsiString);
    /// <summary>IQ3HostConsole, through the redirection</summary>
    procedure Print(const AText: AnsiString);
    /// <summary>com_sv_running of the case</summary>
    function IsRunning: Boolean;
    /// <summary>The level of the case</summary>
    function MapName: AnsiString;
    /// <summary>sv_maxclients of the case</summary>
    function MaxClients: Integer;
    /// <summary>svs.time of the case</summary>
    function Time: Integer;
    /// <summary>The slot of the case</summary>
    function Client(ASlot: Integer): TQ3AdminClient;
    /// <summary>The info string of the case</summary>
    function InfoString(ABit: Integer): AnsiString;
    /// <summary>No case asks for the sectors</summary>
    function SectorEntityCounts: TArray<Integer>;
    /// <summary>A "drop" line; the slot becomes a zombie</summary>
    procedure Kick(ASlot: Integer);
    /// <summary>A "command -1" line</summary>
    procedure Broadcast(const AText: AnsiString);
  end;

  [TestFixture]
  [Category('Q3Host')]
  TTestQ3AdminParity = class // stile-ok: S05 il finto della console e del server serve solo a questa fixture
  strict private
    FOutput: TStringList;
    FScript: TQ3AdminScript;
    FPrint: IQ3HostConsole;
    FConsole: TQ3Console;
    FRemote: IQ3RemoteConsole;
    FCommands: TQ3OperatorCommands;
    FPassword: AnsiString;
    FMilliseconds: Integer;
    FCommandOutput: AnsiString;
    FCommandOutputCount: Integer;
    procedure RunLine(const ALine: string);
    procedure RunClient(const AText: string);
    procedure RunCommand(const ALine: AnsiString);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure ICasiDovrebberoDareLeRisposteDelCVero;
    [Test]
    procedure SenzaDipendenzeIComandiNonDovrebberoNascere;
    [Test]
    procedure SenzaImpostazioniLaConsoleRemotaNonDovrebbeNascere;
  end;

implementation

uses
  DelphiDoom.Console.Q3.Types, DelphiDoom.Q3Host.PrintRedirect, DelphiDoom.Q3Host.ServerSnapshots,
  DelphiDoom.Tests.Shared.Files;

function Unescape(const AText: string): AnsiString;
begin
  Result := AnsiString(AText.Replace('\\', #1).Replace('\n', #10).Replace(#1, '\'));
end;

constructor TQ3AdminScript.Create(const AOutput: TStringList);
begin
  inherited Create;
  FOutput := AOutput;
  Redirect := TQ3PrintRedirect.Create;
  Running := True;
end;

procedure TQ3AdminScript.Escaped(const APrefix: string; const AText: AnsiString);
var
  LText: string;
  LIndex: Integer;
begin
  LText := APrefix;
  for LIndex := 1 to Length(AText) do
    if AText[LIndex] = #10 then
      LText := LText + '\n'
    else if (AText[LIndex] < ' ') or (AText[LIndex] > '~') or (AText[LIndex] = '\') then
      LText := LText + '\x' + LowerCase(IntToHex(Ord(AText[LIndex]), 2))
    else
      LText := LText + Char(Ord(AText[LIndex]));
  FOutput.Add(LText);
end;

procedure TQ3AdminScript.Print(const AText: AnsiString);
begin
  if not Redirect.Capture(AText) then
    Escaped('print: ', AText);
end;

function TQ3AdminScript.IsRunning: Boolean;
begin
  Result := Running;
end;

function TQ3AdminScript.MapName: AnsiString;
begin
  Result := MapText;
end;

function TQ3AdminScript.MaxClients: Integer;
begin
  Result := Slots;
end;

function TQ3AdminScript.Time: Integer;
begin
  Result := Now;
end;

function TQ3AdminScript.SectorEntityCounts: TArray<Integer>;
begin
  Result := nil;
end;

function TQ3AdminScript.Client(ASlot: Integer): TQ3AdminClient;
begin
  Result := Clients[ASlot];
end;

function TQ3AdminScript.InfoString(ABit: Integer): AnsiString;
begin
  if ABit = Q3_CVAR_SERVERINFO then
    Result := ServerInfoText
  else
    Result := SystemInfoText;
end;

procedure TQ3AdminScript.Kick(ASlot: Integer);
begin
  Escaped(Format('drop %d ', [ASlot]), 'was kicked');
  Clients[ASlot].Phase := TQ3ServerClientPhase.Zombie;
  Clients[ASlot].LastPacketTime := Now;
end;

procedure TQ3AdminScript.Broadcast(const AText: AnsiString);
begin
  Escaped('command -1 ', AText);
end;

procedure TTestQ3AdminParity.Setup;
var
  LSettings: TQ3RemoteConsoleSettings;
begin
  FOutput := TStringList.Create;
  FScript := TQ3AdminScript.Create(FOutput);
  FPrint := FScript;
  FConsole := TQ3Console.Create(nil);
  FPassword := '';
  FMilliseconds := 0;
  FCommandOutput := '';
  FCommandOutputCount := 0;
  LSettings.Print := FPrint;
  LSettings.Redirect := FScript.Redirect;
  LSettings.Password :=
    function: AnsiString
    begin
      Result := FPassword;
    end;
  LSettings.Milliseconds :=
    function: Integer
    begin
      Result := FMilliseconds;
    end;
  LSettings.Execute :=
    procedure(ALine: AnsiString)
    var
      LIndex: Integer;
    begin
      FScript.Escaped('execute: ', ALine);
      for LIndex := 1 to FCommandOutputCount do
        FScript.Print(FCommandOutput);
    end;
  LSettings.Send :=
    procedure(AAddress: TQ3NetAddress; AText: AnsiString)
    begin
      FScript.Escaped('oob 10.0.0.9:1234 ', AText);
    end;
  LSettings.AddressText :=
    function(AAddress: TQ3NetAddress): AnsiString
    begin
      Result := '10.0.0.9:1234';
    end;
  FRemote := TQ3RemoteConsole.Create(LSettings);
  FCommands := TQ3OperatorCommands.Create(FScript, FConsole.Arguments, FPrint);
end;

procedure TTestQ3AdminParity.TearDown;
begin
  FreeAndNil(FCommands);
  FRemote := nil;
  FreeAndNil(FConsole);
  FPrint := nil;
  FScript := nil;
  FreeAndNil(FOutput);
end;

// "client slot state score ping qport rate lastpacket address [name]"
procedure TTestQ3AdminParity.RunClient(const AText: string);
var
  LParts: TArray<string>;
  LSlot: Integer;
  LClient: TQ3AdminClient;
begin
  LParts := AText.Split([' ']);
  LSlot := StrToInt(LParts[0]);
  LClient := Default(TQ3AdminClient);
  // clientState_t of the C: free, zombie, connected, primed, active
  LClient.Phase := TQ3ServerClientPhase(StrToInt(LParts[1]));
  LClient.Score := StrToInt(LParts[2]);
  LClient.Ping := StrToInt(LParts[3]);
  LClient.QPort := StrToInt(LParts[4]);
  LClient.Rate := StrToInt(LParts[5]);
  LClient.LastPacketTime := StrToInt(LParts[6]);
  LClient.AddressText := AnsiString(LParts[7]);
  LClient.IsBot := LParts[7] = 'bot';
  LClient.IsHost := LParts[7] = 'loopback';
  if Length(LParts) > 8 then
    // the name is the rest of the line, with its spaces
    LClient.Name := Copy(AnsiString(string.Join(' ', LParts, 8, Length(LParts) - 8)), 1, 31);
  FScript.Clients[LSlot] := LClient;
end;

procedure TTestQ3AdminParity.RunCommand(const ALine: AnsiString);
var
  LName: string;
begin
  FConsole.Arguments.Tokenize(ALine);
  LName := LowerCase(string(FConsole.Arguments.Argv(0)));
  if LName = 'status' then
    FCommands.Status
  else if LName = 'kick' then
    FCommands.Kick
  else if LName = 'clientkick' then
    FCommands.ClientKick
  else if LName = 'say' then
    FCommands.Say
  else if LName = 'serverinfo' then
    FCommands.ServerInfo
  else if LName = 'systeminfo' then
    FCommands.SystemInfo
  else if LName = 'dumpuser' then
    FCommands.DumpUser
  else
    Assert.Fail('unknown command ' + LName);
end;

procedure TTestQ3AdminParity.RunLine(const ALine: string);
var
  LName, LArguments: string;
  LSpace: Integer;
begin
  LSpace := Pos(' ', ALine);
  if LSpace > 0 then
  begin
    LName := Copy(ALine, 1, LSpace - 1);
    LArguments := Copy(ALine, LSpace + 1, MaxInt);
  end
  else
  begin
    LName := ALine;
    LArguments := '';
  end;
  LSpace := Pos(' ', LArguments);
  if LName = 'time' then
  begin
    FMilliseconds := StrToInt(LArguments);
    FScript.Now := FMilliseconds;
  end
  else if LName = 'password' then
  begin
    if LArguments = '-' then
      FPassword := ''
    else
      FPassword := AnsiString(LArguments);
  end
  else if LName = 'output' then
  begin
    if LSpace > 0 then
    begin
      FCommandOutputCount := StrToInt(Copy(LArguments, 1, LSpace - 1));
      FCommandOutput := Unescape(Copy(LArguments, LSpace + 1, MaxInt));
    end
    else
    begin
      FCommandOutputCount := StrToInt(LArguments);
      FCommandOutput := '';
    end;
  end
  else if LName = 'rcon' then
  begin
    FConsole.Arguments.Tokenize(AnsiString(LArguments));
    FRemote.Receive(Default(TQ3NetAddress), FConsole.Arguments);
  end
  else if LName = 'running' then
    FScript.Running := LArguments <> '0'
  else if LName = 'maxclients' then
    FScript.Slots := StrToInt(LArguments)
  else if LName = 'mapname' then
    FScript.MapText := AnsiString(LArguments)
  else if LName = 'client' then
    RunClient(LArguments)
  else if LName = 'userinfo' then
    FScript.Clients[StrToInt(Copy(LArguments, 1, LSpace - 1))].Userinfo :=
      Unescape(Copy(LArguments, LSpace + 1, MaxInt))
  else if LName = 'serverinfo' then
    FScript.ServerInfoText := Unescape(LArguments)
  else if LName = 'systeminfo' then
    FScript.SystemInfoText := Unescape(LArguments)
  else if LName = 'cmd' then
    RunCommand(AnsiString(LArguments))
  else
    Assert.Fail('unknown case line ' + ALine);
end;

procedure TTestQ3AdminParity.ICasiDovrebberoDareLeRisposteDelCVero;
var
  LCases, LGolden: TStringList;
  LLine: string;
  LIndex: Integer;
begin
  LCases := TTestFiles.Lines(TTestFiles.DataFile('Q3Host', 'admin.cases.txt'), TEncoding.ASCII);
  LGolden := TTestFiles.Lines(TTestFiles.DataFile('Q3Host', 'admin.golden.txt'), TEncoding.ASCII);
  try
    for LLine in LCases do
    begin
      if (LLine = '') or (LLine[1] = '#') then
        Continue;
      FScript.Escaped('> ', AnsiString(LLine));
      RunLine(LLine);
    end;
    for LIndex := 0 to LGolden.Count - 1 do
    begin
      Assert.IsTrue(LIndex < FOutput.Count, Format('missing line %d: %s', [LIndex + 1, LGolden[LIndex]]));
      Assert.AreEqual(LGolden[LIndex], FOutput[LIndex], Format('line %d', [LIndex + 1]));
    end;
    Assert.AreEqual(LGolden.Count, FOutput.Count, 'lines');
  finally
    LGolden.Free;
    LCases.Free;
  end;
end;

procedure TTestQ3AdminParity.SenzaDipendenzeIComandiNonDovrebberoNascere;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3OperatorCommands.Create(nil, FConsole.Arguments, FPrint);
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TQ3OperatorCommands.Create(FScript, nil, FPrint);
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TQ3OperatorCommands.Create(FScript, FConsole.Arguments, nil);
    end, EArgumentNilException);
end;

procedure TTestQ3AdminParity.SenzaImpostazioniLaConsoleRemotaNonDovrebbeNascere;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3RemoteConsole.Create(Default(TQ3RemoteConsoleSettings));
    end, EArgumentNilException);
end;

end.
