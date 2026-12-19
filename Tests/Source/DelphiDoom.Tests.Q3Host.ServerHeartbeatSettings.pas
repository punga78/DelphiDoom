{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - com_dedicated and         }
{  sv_master1..5 read from the console of the server                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.ServerHeartbeatSettings;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.Console.Q3.Factory, DelphiDoom.Console.Q3.Types,
  DelphiDoom.Q3Host.MasterHeartbeat.Intf, DelphiDoom.Q3Host.ServerHeartbeatSettings;

type
  [TestFixture]
  [Category('Q3Host')]
  TTestQ3ServerHeartbeatSettings = class
  strict private
    FConsole: TQ3Console;
    FSettings: IQ3HeartbeatSettings;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DedicatedDovrebbeLeggereLaVariabileDedicated;
    [Test]
    procedure UnaVariabileMancanteDovrebbeEssereVuotaENonModificata;
    [Test]
    procedure UnaVariabileNuovaDovrebbeEssereModificataFinoAllAzzeramento;
    [Test]
    procedure UnValoreUgualeNonDovrebbeModificareLaVariabile;
    [Test]
    procedure ClearMasterDovrebbeSvuotareLaVariabile;
    [Test]
    procedure UnaConsoleMancanteDovrebbeSollevareEccezione;
  end;

implementation

uses
  DelphiDoom.Net.Q3.ConsoleInfoWriter;

procedure TTestQ3ServerHeartbeatSettings.Setup;
begin
  FConsole := TQ3Console.Create(nil, nil, nil, TQ3ConsoleInfoWriter.Create);
  FConsole.Init;
  FSettings := TQ3ServerHeartbeatSettings.Create(FConsole.CVars);
end;

procedure TTestQ3ServerHeartbeatSettings.TearDown;
begin
  FSettings := nil;
  FConsole.Free;
end;

procedure TTestQ3ServerHeartbeatSettings.DedicatedDovrebbeLeggereLaVariabileDedicated;
begin
  Assert.AreEqual(0, FSettings.Dedicated);
  FConsole.CVars.Get('dedicated', '0', Q3_CVAR_LATCH);
  FConsole.CVars.Set2('dedicated', '2', True);
  Assert.AreEqual(2, FSettings.Dedicated);
end;

procedure TTestQ3ServerHeartbeatSettings.UnaVariabileMancanteDovrebbeEssereVuotaENonModificata;
begin
  Assert.AreEqual('', string(FSettings.MasterName(0)));
  Assert.IsFalse(FSettings.MasterModified(0));
  // nothing to clear, nothing raised
  FSettings.ClearMasterModified(0);
end;

procedure TTestQ3ServerHeartbeatSettings.UnaVariabileNuovaDovrebbeEssereModificataFinoAllAzzeramento;
begin
  FConsole.CVars.Get('sv_master3', 'host.example', Q3_CVAR_ARCHIVE);
  Assert.AreEqual('host.example', string(FSettings.MasterName(2)));
  Assert.IsTrue(FSettings.MasterModified(2));
  FSettings.ClearMasterModified(2);
  Assert.IsFalse(FSettings.MasterModified(2));
end;

procedure TTestQ3ServerHeartbeatSettings.UnValoreUgualeNonDovrebbeModificareLaVariabile;
begin
  FConsole.CVars.Get('sv_master1', 'host.example', 0);
  FSettings.ClearMasterModified(0);
  FConsole.CVars.Set2('sv_master1', 'host.example', True);
  Assert.IsFalse(FSettings.MasterModified(0), 'stesso valore');
  FConsole.CVars.Set2('sv_master1', 'other.example', True);
  Assert.IsTrue(FSettings.MasterModified(0), 'valore diverso');
end;

procedure TTestQ3ServerHeartbeatSettings.ClearMasterDovrebbeSvuotareLaVariabile;
begin
  FConsole.CVars.Get('sv_master5', 'host.example', Q3_CVAR_ARCHIVE);
  FSettings.ClearMaster(4);
  Assert.AreEqual('', string(FSettings.MasterName(4)));
  Assert.AreEqual('', string(FConsole.CVars.VariableString('sv_master5')));
end;

procedure TTestQ3ServerHeartbeatSettings.UnaConsoleMancanteDovrebbeSollevareEccezione;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3ServerHeartbeatSettings.Create(nil);
    end, EArgumentNilException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3ServerHeartbeatSettings);

end.
