{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the commands the client sends to the server }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software):                 }
{  CL_ForwardCommandToServer, CL_ForwardToServer_f (cl_main.c).                }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.CommandForwarder;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Console.Q3.Intf, DelphiDoom.Q3Host.Intf, DelphiDoom.Quake3.DummyClient;

type
  /// <summary>Sends to the server the lines of the client console that nobody on the client takes</summary>
  IQ3CommandForwarder = interface
    ['{B7E2C4A1-9D38-4F65-8A0B-3C51D6E97F24}']
    /// <summary>
    ///   CL_ForwardCommandToServer: the line goes as a reliable command (the name alone when it has no arguments).
    ///   A key up ("-...") is ignored; a key down ("+...") and everything before the connection are unknown
    /// </summary>
    procedure Forward(const AText: AnsiString);
    /// <summary>The command "cmd" (CL_ForwardToServer_f): the arguments go to the server as they are</summary>
    procedure ForwardArguments;
  end;

  /// <summary>
  ///   The forwarding of the client. The arguments are the ones of the console that runs the line: they hold its
  ///   tokens
  /// </summary>
  // stile-ok: S05 il contratto del forwarder sta con la sua unica classe
  TQ3CommandForwarder = class(TInterfacedObject, IQ3CommandForwarder)
  strict private
    FArguments: IQ3CommandArguments;
    FPrint: IQ3HostConsole;
    FPhase: TFunc<TQ3DummyClientPhase>;
    FAddReliableCommand: TProc<AnsiString>;
  public
    /// <summary>
    ///   APhase says how far the client is; AAddReliableCommand is CL_AddReliableCommand. EArgumentNilException if
    ///   one of the four is missing
    /// </summary>
    constructor Create(const AArguments: IQ3CommandArguments; const APrint: IQ3HostConsole;
      const APhase: TFunc<TQ3DummyClientPhase>; const AAddReliableCommand: TProc<AnsiString>);
    /// <inheritdoc/>
    procedure Forward(const AText: AnsiString);
    /// <inheritdoc/>
    procedure ForwardArguments;
  end;

implementation

const
  SUnknownCommand: AnsiString = 'Unknown command "';
  SNotConnected: AnsiString = 'Not connected to a server.';

{ TQ3CommandForwarder }

constructor TQ3CommandForwarder.Create(const AArguments: IQ3CommandArguments; const APrint: IQ3HostConsole;
  const APhase: TFunc<TQ3DummyClientPhase>; const AAddReliableCommand: TProc<AnsiString>);
begin
  inherited Create;
  if not Assigned(AArguments) then
    raise EArgumentNilException.Create('AArguments');
  if not Assigned(APrint) then
    raise EArgumentNilException.Create('APrint');
  if not Assigned(APhase) then
    raise EArgumentNilException.Create('APhase');
  if not Assigned(AAddReliableCommand) then
    raise EArgumentNilException.Create('AAddReliableCommand');
  FArguments := AArguments;
  FPrint := APrint;
  FPhase := APhase;
  FAddReliableCommand := AAddReliableCommand;
end;

procedure TQ3CommandForwarder.Forward(const AText: AnsiString);
var
  LName: AnsiString;
  LFirst: AnsiString;
begin
  LName := FArguments.Argv(0);
  LFirst := Copy(LName, 1, 1);
  // key up commands are ignored
  if LFirst = '-' then
    Exit;
  if (LFirst = '+') or not (FPhase() in [TQ3DummyClientPhase.Loading, TQ3DummyClientPhase.Playing]) then
  begin
    FPrint.Print(SUnknownCommand + LName + '"'#10);
    Exit;
  end;
  if FArguments.Count > 1 then
    FAddReliableCommand(AText)
  else
    FAddReliableCommand(LName);
end;

procedure TQ3CommandForwarder.ForwardArguments;
begin
  if FPhase() <> TQ3DummyClientPhase.Playing then
  begin
    FPrint.Print(SNotConnected + #10);
    Exit;
  end;
  // the first word ("cmd") is not forwarded
  if FArguments.Count > 1 then
    FAddReliableCommand(FArguments.Args);
end;

end.
