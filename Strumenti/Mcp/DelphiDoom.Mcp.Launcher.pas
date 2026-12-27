{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - what the program does, over any three streams      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Launcher;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.Classes;

type
  /// <summary>
  ///   The body of DDMcp: reads the options, assembles the server over the stream transport and
  ///   answers until the input ends. Messages for people go to AErrors (stderr), never to AOutput
  ///   (stdout carries only the protocol)
  /// </summary>
  TMcpLauncher = class
  strict private
    class procedure WriteText(AStream: TStream; const AText: string); static;
  public
    /// <summary>0 when the input ended normally, 2 for wrong options or a fatal error</summary>
    class function Run(const AArguments: TArray<string>; AInput, AOutput, AErrors: TStream): Integer; static;
  end;

implementation

uses
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.CommandLine,
  DelphiDoom.Mcp.Transport.Intf,
  DelphiDoom.Mcp.StreamTransport,
  DelphiDoom.Mcp.Server.Intf,
  DelphiDoom.Mcp.Factory;

const
  EXIT_OK = 0;
  EXIT_ERROR = 2;

resourcestring
  SError = 'DDMcp: %s';

{ TMcpLauncher }

class procedure TMcpLauncher.WriteText(AStream: TStream; const AText: string);
var
  LBytes: TBytes;
begin
  if not Assigned(AStream) then
    Exit;
  LBytes := TEncoding.UTF8.GetBytes(AText + sLineBreak);
  AStream.WriteBuffer(LBytes[0], Length(LBytes));
end;

class function TMcpLauncher.Run(const AArguments: TArray<string>; AInput, AOutput, AErrors: TStream): Integer;
var
  LOptions: TMcpOptions;
  LTransport: IMcpTransport;
  LServer: IMcpServer;
begin
  try
    LOptions := TMcpCommandLine.Parse(AArguments);
    if LOptions.ShowHelp then
    begin
      WriteText(AErrors, TMcpCommandLine.Usage);
      Exit(EXIT_OK);
    end;
    LTransport := TMcpStreamTransport.Create(AInput, AOutput, False);
    LServer := TMcpFactory.CreateServer(LTransport, LOptions);
    LServer.Run;
    Result := EXIT_OK;
  except
    on E: Exception do
    begin
      WriteText(AErrors, Format(SError, [E.Message]));
      if E is EMcpException then
        WriteText(AErrors, TMcpCommandLine.Usage);
      Result := EXIT_ERROR;
    end;
  end;
end;

end.
