{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the Quake III host library - the BSP of the bot   }
{  library (TQ3BotBsp)                                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.BotBsp;

{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Q3Host')]
  [Category('Q3HostBot')]
  TTestQ3HostBotBsp = class
  public
    [Test]
    procedure LaMemoriaCollegataNonDovrebbeTrattenereLaMacchina;
  end;

implementation

uses
  DelphiDoom.Qvm.Intf, DelphiDoom.Qvm.Factory, DelphiDoom.Q3Host.Bot.Bsp, DelphiDoom.Aas.Move.Intf,
  DelphiDoom.Tests.Qvm.Programs, DelphiDoom.Tests.Qvm.Support;

// a routine of its own: the temporary interface the compiler makes for Memory dies with it
procedure AttachTwice(ABsp: TQ3BotBsp; const AMachine: IQvmMachine);
begin
  ABsp.Attach(AMachine.Memory);
  ABsp.Attach(AMachine.Memory);
end;

procedure TTestQ3HostBotBsp.LaMemoriaCollegataNonDovrebbeTrattenereLaMacchina;
var
  LBsp: TQ3BotBsp;
  LKeeper: IAasBspWorld;
  LMachine: IQvmMachine;
  [weak] LWatched: IQvmMachine;
  LText: Integer;
begin
  LBsp := TQ3BotBsp.Create(nil, nil);
  LKeeper := LBsp;
  LMachine := TQvmFactory.CreateMachine('botbsp', TQvmPrograms.AnySystemCall(LText), TQvmNullHost.Create);
  LWatched := LMachine;
  AttachTwice(LBsp, LMachine);
  LMachine := nil;
  // the machine holds the host that holds the bot library: a reference here is a cycle that never ends
  Assert.IsFalse(Assigned(LWatched));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3HostBotBsp);

end.
