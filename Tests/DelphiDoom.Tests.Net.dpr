{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the net library (DUnitX)                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.Net;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  DelphiDoom.Tests.Shared.GuardedMemory in 'Source\DelphiDoom.Tests.Shared.GuardedMemory.pas',
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  DelphiDoom.Logging.Types in '..\Framework\Base\Logging\DelphiDoom.Logging.Types.pas',
  DelphiDoom.Logging.Intf in '..\Framework\Base\Logging\DelphiDoom.Logging.Intf.pas',
  DelphiDoom.Logging.LogSink.Intf in '..\Framework\Base\Logging\DelphiDoom.Logging.LogSink.Intf.pas',
  DelphiDoom.Clock.Intf in '..\Framework\Base\Clock\DelphiDoom.Clock.Intf.pas',
  DelphiDoom.Clock.ClockCounters.Intf in '..\Framework\Base\Clock\DelphiDoom.Clock.ClockCounters.Intf.pas',
  DelphiDoom.Clock.ClockSource.Intf in '..\Framework\Base\Clock\DelphiDoom.Clock.ClockSource.Intf.pas',
  DelphiDoom.Clock.TimerResolutionLease.Intf in '..\Framework\Base\Clock\DelphiDoom.Clock.TimerResolutionLease.Intf.pas',
  DelphiDoom.Clock.TimerResolutionSystem.Intf in '..\Framework\Base\Clock\DelphiDoom.Clock.TimerResolutionSystem.Intf.pas',
  DelphiDoom.GameState.Intf in '..\IdTech1\GameState\DelphiDoom.GameState.Intf.pas',
  DelphiDoom.Net.Transport.Types in '..\Framework\Sistema\NetTransport\DelphiDoom.Net.Transport.Types.pas',
  DelphiDoom.Net.Transport.Intf in '..\Framework\Sistema\NetTransport\DelphiDoom.Net.Transport.Intf.pas',
  DelphiDoom.Net.Types in '..\IdTech1\Net\DelphiDoom.Net.Types.pas',
  DelphiDoom.Net.Intf in '..\IdTech1\Net\DelphiDoom.Net.Intf.pas',
  DelphiDoom.Net.PacketCodec in '..\IdTech1\Net\DelphiDoom.Net.PacketCodec.pas',
  DelphiDoom.Net.TicSync in '..\IdTech1\Net\DelphiDoom.Net.TicSync.pas',
  DelphiDoom.Net.ConsistencyTracker in '..\IdTech1\Net\DelphiDoom.Net.ConsistencyTracker.pas',
  DelphiDoom.Net.StartArbiter in '..\IdTech1\Net\DelphiDoom.Net.StartArbiter.pas',
  DelphiDoom.Net.NodeListParser in '..\Framework\Sistema\NetTransport\DelphiDoom.Net.NodeListParser.pas',
  DelphiDoom.Net.WinsockTransport in '..\Framework\Sistema\NetTransport\DelphiDoom.Net.WinsockTransport.pas',
  DelphiDoom.Net.Factory in '..\IdTech1\Net\DelphiDoom.Net.Factory.pas',
  DelphiDoom.MathCore.TableCrc32 in '..\Framework\Matematica\MathCore\DelphiDoom.MathCore.TableCrc32.pas',
  DelphiDoom.MathCore.Crc32 in '..\Framework\Matematica\MathCore\DelphiDoom.MathCore.Crc32.pas',
  DelphiDoom.IdLib.Core.Intf in '..\Framework\Matematica\IdLib\Core\DelphiDoom.IdLib.Core.Intf.pas',
  DelphiDoom.IdLib.IdLibCVars.Intf in '..\Framework\Matematica\IdLib\Core\DelphiDoom.IdLib.IdLibCVars.Intf.pas',
  DelphiDoom.IdLib.IdLibFileData in '..\Framework\Matematica\IdLib\Core\DelphiDoom.IdLib.IdLibFileData.pas',
  DelphiDoom.IdLib.IdLibFileSystem.Intf in '..\Framework\Matematica\IdLib\Core\DelphiDoom.IdLib.IdLibFileSystem.Intf.pas',
  DelphiDoom.IdLib.Core.Exceptions in '..\Framework\Matematica\IdLib\Core\DelphiDoom.IdLib.Core.Exceptions.pas',
  DelphiDoom.IdLib.Text.Strings in '..\Framework\Matematica\IdLib\Text\DelphiDoom.IdLib.Text.Strings.pas',
  DelphiDoom.IdLib.Text.Types in '..\Framework\Matematica\IdLib\Text\DelphiDoom.IdLib.Text.Types.pas',
  DelphiDoom.IdLib.Text.Token in '..\Framework\Matematica\IdLib\Text\DelphiDoom.IdLib.Text.Token.pas',
  DelphiDoom.IdLib.Math.Math in '..\Framework\Matematica\IdLib\Math\DelphiDoom.IdLib.Math.Math.pas',
  DelphiDoom.IdLib.Math.Random in '..\Framework\Matematica\IdLib\Math\DelphiDoom.IdLib.Math.Random.pas',
  DelphiDoom.IdLib.Math.Vec2 in '..\Framework\Matematica\IdLib\Math\DelphiDoom.IdLib.Math.Vec2.pas',
  DelphiDoom.IdLib.Math.Vec3 in '..\Framework\Matematica\IdLib\Math\DelphiDoom.IdLib.Math.Vec3.pas',
  DelphiDoom.IdLib.Math.Vec4 in '..\Framework\Matematica\IdLib\Math\DelphiDoom.IdLib.Math.Vec4.pas',
  DelphiDoom.Scanner.IdCNumbers in '..\Framework\Base\Scanner\DelphiDoom.Scanner.IdCNumbers.pas',
  DelphiDoom.Scanner.IdParser.Intf in '..\Framework\Base\Scanner\IdParser\DelphiDoom.Scanner.IdParser.Intf.pas',
  DelphiDoom.MathCore.Float.Angles in '..\Framework\Matematica\MathCore\DelphiDoom.MathCore.Float.Angles.pas',
  DelphiDoom.MathCore.Float.Mat3 in '..\Framework\Matematica\MathCore\DelphiDoom.MathCore.Float.Mat3.pas',
  DelphiDoom.Scanner.IdDict in '..\Framework\Base\Scanner\DelphiDoom.Scanner.IdDict.pas',
  DelphiDoom.Net.BitMessage.Types in '..\IdTech1\Net\DelphiDoom.Net.BitMessage.Types.pas',
  DelphiDoom.Net.BitMessage.Intf in '..\IdTech1\Net\DelphiDoom.Net.BitMessage.Intf.pas',
  DelphiDoom.Net.BitMessage in '..\IdTech1\Net\DelphiDoom.Net.BitMessage.pas',
  DelphiDoom.Net.BitMessageDelta in '..\IdTech1\Net\DelphiDoom.Net.BitMessageDelta.pas',
  DelphiDoom.Net.Q3.Types in '..\IdTech4\NetQ3\DelphiDoom.Net.Q3.Types.pas',
  DelphiDoom.Net.Q3.Intf in '..\IdTech4\NetQ3\DelphiDoom.Net.Q3.Intf.pas',
  DelphiDoom.Net.Q3.AdaptiveHuffman in '..\IdTech4\NetQ3\DelphiDoom.Net.Q3.AdaptiveHuffman.pas',
  DelphiDoom.Net.Q3.MessageHuffman in '..\IdTech4\NetQ3\DelphiDoom.Net.Q3.MessageHuffman.pas',
  DelphiDoom.Net.Q3.Message in '..\IdTech4\NetQ3\DelphiDoom.Net.Q3.Message.pas',
  DelphiDoom.Net.Q3.HuffmanCompressor in '..\IdTech4\NetQ3\DelphiDoom.Net.Q3.HuffmanCompressor.pas',
  DelphiDoom.Net.Q3.NetFieldTable in '..\IdTech4\NetQ3\DelphiDoom.Net.Q3.NetFieldTable.pas',
  DelphiDoom.Net.Q3.UserCmdCodec in '..\IdTech4\NetQ3\DelphiDoom.Net.Q3.UserCmdCodec.pas',
  DelphiDoom.Net.Q3.EntityStateCodec in '..\IdTech4\NetQ3\DelphiDoom.Net.Q3.EntityStateCodec.pas',
  DelphiDoom.Net.Q3.PlayerStateCodec in '..\IdTech4\NetQ3\DelphiDoom.Net.Q3.PlayerStateCodec.pas',
  DelphiDoom.Net.Q3.Netchan in '..\IdTech4\NetQ3\DelphiDoom.Net.Q3.Netchan.pas',
  DelphiDoom.Net.Q3.InfoString in '..\IdTech4\NetQ3\DelphiDoom.Net.Q3.InfoString.pas',
  DelphiDoom.Net.Q3.ServerMessage.Intf in '..\IdTech4\NetQ3\DelphiDoom.Net.Q3.ServerMessage.Intf.pas',
  DelphiDoom.Net.Q3.ServerMessageParser in '..\IdTech4\NetQ3\DelphiDoom.Net.Q3.ServerMessageParser.pas',
  DelphiDoom.Net.Q3.DemoReader in '..\IdTech4\NetQ3\DelphiDoom.Net.Q3.DemoReader.pas',
  DelphiDoom.Net.Q3.ProtocolProfile in '..\IdTech4\NetQ3\DelphiDoom.Net.Q3.ProtocolProfile.pas',
  DelphiDoom.Net.Q3.Factory in '..\IdTech4\NetQ3\DelphiDoom.Net.Q3.Factory.pas',
  DelphiDoom.Tests.Net.Q3Fakes in 'Source\DelphiDoom.Tests.Net.Q3Fakes.pas',
  DelphiDoom.Tests.Net.Q3Parity in 'Source\DelphiDoom.Tests.Net.Q3Parity.pas',
  DelphiDoom.Tests.Net.Q3NetchanIoq3 in 'Source\DelphiDoom.Tests.Net.Q3NetchanIoq3.pas',
  DelphiDoom.Tests.Net.Q3 in 'Source\DelphiDoom.Tests.Net.Q3.pas',
  DelphiDoom.Tests.Net.Q3.InfoString in 'Source\DelphiDoom.Tests.Net.Q3.InfoString.pas',
  DelphiDoom.Tests.Net.Q3.ServerMessageParser in 'Source\DelphiDoom.Tests.Net.Q3.ServerMessageParser.pas',
  DelphiDoom.Tests.Net.Q3.DemoReader in 'Source\DelphiDoom.Tests.Net.Q3.DemoReader.pas',
  DelphiDoom.Tests.Net.Q3.RealDemos in 'Source\DelphiDoom.Tests.Net.Q3.RealDemos.pas',
  DelphiDoom.Tests.Net.Q3.ProtocolProfile in 'Source\DelphiDoom.Tests.Net.Q3.ProtocolProfile.pas',
  DelphiDoom.Tests.Net.BitMessage in 'Source\DelphiDoom.Tests.Net.BitMessage.pas',
  DelphiDoom.Tests.Net.BitMessageParity in 'Source\DelphiDoom.Tests.Net.BitMessageParity.pas',
  DelphiDoom.Tests.Net.Fakes in 'Source\DelphiDoom.Tests.Net.Fakes.pas',
  DelphiDoom.Tests.Net.PacketCodec in 'Source\DelphiDoom.Tests.Net.PacketCodec.pas',
  DelphiDoom.Tests.Net.TicSync in 'Source\DelphiDoom.Tests.Net.TicSync.pas',
  DelphiDoom.Tests.Net.TicPlanner in 'Source\DelphiDoom.Tests.Net.TicPlanner.pas',
  DelphiDoom.Tests.Net.ConsistencyTracker in 'Source\DelphiDoom.Tests.Net.ConsistencyTracker.pas',
  DelphiDoom.Tests.Net.StartArbiter in 'Source\DelphiDoom.Tests.Net.StartArbiter.pas',
  DelphiDoom.Tests.Net.NodeListParser in 'Source\DelphiDoom.Tests.Net.NodeListParser.pas',
  DelphiDoom.Net.Datagram6.Types in '..\Framework\Sistema\NetTransport\DelphiDoom.Net.Datagram6.Types.pas',
  DelphiDoom.Net.Datagram6.Intf in '..\Framework\Sistema\NetTransport\DelphiDoom.Net.Datagram6.Intf.pas',
  DelphiDoom.Net.Datagram6.Multicast.Intf in '..\Framework\Sistema\NetTransport\DelphiDoom.Net.Datagram6.Multicast.Intf.pas',
  DelphiDoom.Net.Ip6.Text in '..\Framework\Sistema\NetTransport\DelphiDoom.Net.Ip6.Text.pas',
  DelphiDoom.Net.Datagram6.WinsockTypes in '..\Framework\Sistema\NetTransport\DelphiDoom.Net.Datagram6.WinsockTypes.pas',
  DelphiDoom.Net.Datagram6.WinsockSocket in '..\Framework\Sistema\NetTransport\DelphiDoom.Net.Datagram6.WinsockSocket.pas',
  DelphiDoom.Net.Datagram6.WinsockUdp in '..\Framework\Sistema\NetTransport\DelphiDoom.Net.Datagram6.WinsockUdp.pas',
  DelphiDoom.Tests.Net.Ip6Text in 'Source\DelphiDoom.Tests.Net.Ip6Text.pas',
  DelphiDoom.Tests.Net.WinsockTransport in 'Source\DelphiDoom.Tests.Net.WinsockTransport.pas',
  DelphiDoom.Tests.Net.Winsock6 in 'Source\DelphiDoom.Tests.Net.Winsock6.pas',
  DelphiDoom.Net.Datagram6.PeerTransport in '..\Framework\Sistema\NetTransport\DelphiDoom.Net.Datagram6.PeerTransport.pas',
  DelphiDoom.Tests.Net.Datagram6PeerTransport in 'Source\DelphiDoom.Tests.Net.Datagram6PeerTransport.pas',
  DelphiDoom.Net.Datagram.PeerTransport in '..\Framework\Sistema\NetTransport\DelphiDoom.Net.Datagram.PeerTransport.pas',
  DelphiDoom.Tests.Net.FakeDatagramSocket in 'Source\DelphiDoom.Tests.Net.FakeDatagramSocket.pas',
  DelphiDoom.Tests.Net.DatagramPeerTransport in 'Source\DelphiDoom.Tests.Net.DatagramPeerTransport.pas',
  DelphiDoom.Tests.Shared.Skip in 'Source\DelphiDoom.Tests.Shared.Skip.pas',
  DelphiDoom.Tests.Net.WinsockLoopback in 'Source\DelphiDoom.Tests.Net.WinsockLoopback.pas';

var
  Runner: ITestRunner;
  Results: IRunResults;
  Logger: ITestLogger;
  NUnitLogger: ITestLogger;

begin
  try
    TDUnitX.CheckCommandLine;
    Runner := TDUnitX.CreateRunner;
    Runner.UseRTTI := True;
    Runner.FailsOnNoAsserts := False;

    Logger := TDUnitXConsoleLogger.Create(True);
    Runner.AddLogger(Logger);
    NUnitLogger := TDUnitXXMLNUnitFileLogger.Create(TDUnitX.Options.XMLOutputFile);
    Runner.AddLogger(NUnitLogger);

    Results := Runner.Execute;
    if not Results.AllPassed then
      System.ExitCode := EXIT_ERRORS;

{$IFNDEF CI}
    if TDUnitX.Options.ExitBehavior = TDUnitXExitBehavior.Pause then
    begin
      System.Write('Done.. press <Enter> key to quit.');
      System.Readln;
    end;
{$ENDIF}
  except
    on E: Exception do
      System.Writeln(E.ClassName, ': ', E.Message);
  end;
end.
