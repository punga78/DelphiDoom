{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - starts a program and waits for it                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.ProcessRunner.Intf;

{$I DelphiDoom.Mcp.inc}

interface

uses
  DelphiDoom.Mcp.GameRun.Types;

type
  /// <summary>
  ///   Starts a program without a window and without the standard handles of the server (they
  ///   carry the protocol), waits for it at most the timeout and ends it then. A program that can
  ///   not be started is an EMcpToolException
  /// </summary>
  IMcpProcessRunner = interface
    ['{C4A9E2F1-7B36-4D58-9E0A-52F1D8B36C47}']
    /// <summary>Runs the program of ARequest to its end or to the timeout</summary>
    function Run(const ARequest: TMcpProcessRequest): TMcpProcessResult;
  end;

implementation

end.
