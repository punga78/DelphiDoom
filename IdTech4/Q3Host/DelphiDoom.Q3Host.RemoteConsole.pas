{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the remote console of the server       }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software):                 }
{  SVC_RemoteCommand and SV_FlushRedirect (sv_main.c). Copyright (C)           }
{  1999-2005 Id Software, Inc. This unit is derived from the Quake III Arena   }
{  source code and is therefore available under the GNU General Public         }
{  License, version 2 or (at your option) any later version.                   }
{                                                                              }
{******************************************************************************}
{$Q-}
{$R-}
unit DelphiDoom.Q3Host.RemoteConsole;
{$I DelphiDoom.Q3Host.inc}

// Overflow and range checks are off: the milliseconds are an unsigned int of the C.

interface

uses
  System.SysUtils, DelphiDoom.Console.Q3.Intf, DelphiDoom.Net.Q3.Types, DelphiDoom.Q3Host.Intf,
  DelphiDoom.Q3Host.PrintRedirect.Intf, DelphiDoom.Q3Host.RemoteConsole.Intf;

type
  /// <summary>What the remote console works with; nothing may be missing</summary>
  TQ3RemoteConsoleSettings = record
    /// <summary>The variable rconPassword of the server, read at every datagram</summary>
    Password: TFunc<AnsiString>;
    /// <summary>Com_Milliseconds</summary>
    Milliseconds: TFunc<Integer>;
    /// <summary>The redirection of the console Print writes on</summary>
    Redirect: IQ3PrintRedirect;
    Print: IQ3HostConsole;
    /// <summary>Cmd_ExecuteString on the console of the server</summary>
    Execute: TProc<AnsiString>;
    /// <summary>NET_OutOfBandPrint</summary>
    Send: TProc<TQ3NetAddress, AnsiString>;
    /// <summary>NET_AdrToString</summary>
    AddressText: TFunc<TQ3NetAddress, AnsiString>;
  end;

  /// <summary>
  ///   "rcon password command": the command runs on the console of the server and what it prints goes back in "print"
  ///   datagrams. One datagram every 500 milliseconds at most, the others are ignored; without a password on the
  ///   server nothing runs
  /// </summary>
  // stile-ok: S05 record dei parametri usato solo da questa classe
  TQ3RemoteConsole = class(TInterfacedObject, IQ3RemoteConsole)
  strict private
    const
      INTERVAL_MILLISECONDS = 500;
      // SV_OUTPUTBUF_LENGTH
      OUTPUT_CAPACITY = 1024 - 16;
      // remaining[1024]
      MAX_COMMAND = 1023;
    var
      FSettings: TQ3RemoteConsoleSettings;
      FLastTime: Cardinal;
    class function CommandOf(const ALine: AnsiString): AnsiString; static;
    procedure Run(const AFrom: TQ3NetAddress; const AGiven, ALine: AnsiString; AValid: Boolean);
  public
    /// <summary>EArgumentNilException when something of the settings is missing</summary>
    constructor Create(const ASettings: TQ3RemoteConsoleSettings);
    /// <summary>IQ3RemoteConsole.Receive</summary>
    procedure Receive(const AFrom: TQ3NetAddress; const AArguments: IQ3CommandArguments);
  end;

implementation

resourcestring
  SBadRcon = 'Bad rcon from %s:'#10'%s'#10;
  SRcon = 'Rcon from %s:'#10'%s'#10;

const
  SNoPassword: AnsiString = 'No rconpassword set on the server.'#10;
  SBadPassword: AnsiString = 'Bad rconpassword.'#10;
  SPrintHeader: AnsiString = 'print'#10;

constructor TQ3RemoteConsole.Create(const ASettings: TQ3RemoteConsoleSettings);
begin
  inherited Create;
  if not Assigned(ASettings.Password) or not Assigned(ASettings.Milliseconds) or not Assigned(ASettings.Redirect) or
    not Assigned(ASettings.Print) or not Assigned(ASettings.Execute) or not Assigned(ASettings.Send) or
    not Assigned(ASettings.AddressText) then
    raise EArgumentNilException.Create('ASettings');
  FSettings := ASettings;
end;

// "rcon <password> <command>": the command is cut from the line, so its quotes stay
class function TQ3RemoteConsole.CommandOf(const ALine: AnsiString): AnsiString;
var
  LIndex: Integer;

  procedure Skip(ASpaces: Boolean);
  begin
    while (LIndex <= Length(ALine)) and ((ALine[LIndex] = ' ') = ASpaces) do
      Inc(LIndex);
  end;

begin
  LIndex := 5;
  Skip(True);
  Skip(False);
  Skip(True);
  Result := Copy(ALine, LIndex, MAX_COMMAND);
end;

procedure TQ3RemoteConsole.Receive(const AFrom: TQ3NetAddress; const AArguments: IQ3CommandArguments);
var
  LTime: Cardinal;
  LPassword: AnsiString;
  LValid: Boolean;
  LText: string;
begin
  LTime := Cardinal(FSettings.Milliseconds());
  if LTime < Cardinal(FLastTime + INTERVAL_MILLISECONDS) then
    Exit;
  FLastTime := LTime;
  LPassword := FSettings.Password();
  LValid := (LPassword <> '') and (AArguments.Argv(1) = LPassword);
  if LValid then
    LText := SRcon
  else
    LText := SBadRcon;
  FSettings.Print.Print(AnsiString(Format(LText, [string(FSettings.AddressText(AFrom)), string(AArguments.Argv(2))])));
  // the command tokenizes in the same arguments: the line is copied first
  Run(AFrom, LPassword, AArguments.Cmd, LValid);
end;

procedure TQ3RemoteConsole.Run(const AFrom: TQ3NetAddress; const AGiven, ALine: AnsiString; AValid: Boolean);
var
  LTarget: TQ3NetAddress;
begin
  LTarget := AFrom;
  FSettings.Redirect.Start(OUTPUT_CAPACITY,
    procedure(AText: AnsiString)
    begin
      FSettings.Send(LTarget, SPrintHeader + AText);
    end);
  try
    if AGiven = '' then
      FSettings.Print.Print(SNoPassword)
    else if not AValid then
      FSettings.Print.Print(SBadPassword)
    else
      FSettings.Execute(CommandOf(ALine));
  finally
    FSettings.Redirect.Stop;
  end;
end;

end.
