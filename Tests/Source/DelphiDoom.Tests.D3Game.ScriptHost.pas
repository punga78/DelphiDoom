{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the host of the script machine}
{                                                                              }
{  The game is the one of the world rig; the machine has the files and the log }
{  of the fakes. No game data.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.ScriptHost;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.DoomScript.Intf, DelphiDoom.D3Game.ScriptHost,   DelphiDoom.Tests.D3Game.WorldRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameScriptHost = class
  strict private
    FRig: TD3WorldRig;
    FHost: TD3ScriptHost;
    FHostRef: IDoomScriptHost;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure IlTempoDovrebbeEssereQuelloRicevutoENonQuelloDelGioco;
    [Test]
    procedure IlCasoDovrebbeEssereIlGeneratoreDelGioco;
    [Test]
    procedure SenzaGiocoIlCasoDovrebbeDareErrore;
    [Test]
    procedure IPercorsiSottoLaCartellaBaseDovrebberoTornareRelativi;
    [Test]
    procedure SenzaCartellaBaseIlPercorsoDovrebbeRestareUguale;
    [Test]
    procedure SenzaVariabiliNonDovrebbeEsserciNessunaModalita;
    [Test]
    procedure UnEventoNonSupportatoDovrebbeAvvisareSoloLaPrimaVolta;
    [Test]
    procedure UnEventoNonSupportatoDiversoDovrebbeAvvisareDiNuovo;
    [Test]
    procedure LaStampaDiDebugSenzaDeveloperNonDovrebbeScrivereNulla;
    [Test]
    procedure UnoScriptDovrebbeAspettareIlTempoDellOrologioEEstrarreDalGioco;
  end;

implementation

uses
  System.SysUtils, System.Classes, DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.IdLib.Math.Random,
  DelphiDoom.DoomScript.Factory, DelphiDoom.DoomScript.Machine, DelphiDoom.D3Game.LogPrinter,
  DelphiDoom.D3Game.Types, DelphiDoom.Tests.IdLib.Fakes;

const
  SBasePath = 'C:\doom3\base';
  SScriptName = 'script/doom_main.script';
  SScript = 'scriptEvent void wait( float time );'#10 +
    'scriptEvent void println( string text );'#10 +
    'scriptEvent float random( float range );'#10 +
    'void main() {'#10 +
    '  sys.wait( 0.05 );'#10 +
    '  sys.println( "after wait" );'#10 +
    '  sys.random( 1 );'#10 +
    '}'#10;

{ TTestD3GameScriptHost }

procedure TTestD3GameScriptHost.Setup;
begin
  FRig := TD3WorldRig.Create;
  FHost := TD3ScriptHost.Create(nil, TD3GameLogPrinter.Create(TIdLibLogRecorder.Create), SBasePath);
  FHostRef := FHost;
  FHost.Attach(FRig.Game);
end;

procedure TTestD3GameScriptHost.TearDown;
begin
  FHost.Attach(nil);
  FHostRef := nil;
  FreeAndNil(FRig);
end;

procedure TTestD3GameScriptHost.IlTempoDovrebbeEssereQuelloRicevutoENonQuelloDelGioco;
begin
  FHost.SetTime(160);
  Assert.AreEqual(160, FHostRef.GetTime);
  Assert.AreEqual(160, FHostRef.GetRealClientTime);
  Assert.AreEqual(0, FRig.Game.Time);
  Assert.AreEqual(FRig.Game.Msec, FHostRef.GetFrameMsec);
end;

procedure TTestD3GameScriptHost.IlCasoDovrebbeEssereIlGeneratoreDelGioco;
var
  LExpected: TIdRandom;
begin
  FRig.Game.SetRandomSeed(0);
  LExpected := TIdRandom.Create(0);
  Assert.IsTrue(LExpected.RandomFloat = FHostRef.RandomFloat);
  Assert.IsTrue(LExpected.CRandomFloat = FRig.Game.CRandomFloat);
end;

procedure TTestD3GameScriptHost.SenzaGiocoIlCasoDovrebbeDareErrore;
begin
  FHost.Attach(nil);
  Assert.AreEqual(D3_USERCMD_MSEC, FHostRef.GetFrameMsec);
  Assert.WillRaise(
    procedure
    begin
      FHostRef.RandomFloat;
    end, ED3GameException);
end;

procedure TTestD3GameScriptHost.IPercorsiSottoLaCartellaBaseDovrebberoTornareRelativi;
begin
  Assert.AreEqual(SScriptName,
    string(FHostRef.OSPathToRelativePath(FHostRef.RelativePathToOSPath(SScriptName))));
  Assert.AreEqual('', string(FHostRef.OSPathToRelativePath('D:\other\file.script')));
end;

procedure TTestD3GameScriptHost.SenzaCartellaBaseIlPercorsoDovrebbeRestareUguale;
var
  LHost: IDoomScriptHost;
begin
  LHost := TD3ScriptHost.Create(nil, nil);
  Assert.AreEqual(SScriptName, string(LHost.RelativePathToOSPath(SScriptName)));
  Assert.AreEqual(SScriptName, string(LHost.OSPathToRelativePath(SScriptName)));
end;

procedure TTestD3GameScriptHost.SenzaVariabiliNonDovrebbeEsserciNessunaModalita;
begin
  Assert.IsFalse(FHostRef.DebugScript);
  Assert.IsFalse(FHostRef.Developer);
  Assert.IsFalse(FHostRef.Disassemble);
end;

procedure TTestD3GameScriptHost.UnEventoNonSupportatoDovrebbeAvvisareSoloLaPrimaVolta;
var
  LLog: TIdLibLogRecorder;
  LLogRef: IIdLibLog;
  LHost: TD3ScriptHost;
  LHostRef: IDoomScriptHost;
begin
  LLog := TIdLibLogRecorder.Create;
  LLogRef := LLog;
  LHost := TD3ScriptHost.Create(nil, TD3GameLogPrinter.Create(LLogRef));
  LHostRef := LHost;
  LHost.EventNotSupported('turnTo', 'zombie1');
  LHost.EventNotSupported('turnTo', 'zombie2');
  Assert.AreEqual(1, LLog.Entries.Count);
  Assert.IsTrue(LLog.Entries[0].Contains('turnTo'));
  Assert.IsTrue(LLog.Entries[0].Contains('zombie1'));
end;

procedure TTestD3GameScriptHost.UnEventoNonSupportatoDiversoDovrebbeAvvisareDiNuovo;
var
  LLog: TIdLibLogRecorder;
  LLogRef: IIdLibLog;
  LHost: TD3ScriptHost;
  LHostRef: IDoomScriptHost;
begin
  LLog := TIdLibLogRecorder.Create;
  LLogRef := LLog;
  LHost := TD3ScriptHost.Create(nil, TD3GameLogPrinter.Create(LLogRef));
  LHostRef := LHost;
  LHost.EventNotSupported('turnTo', 'zombie1');
  LHost.EventNotSupported('facingIdeal', 'zombie1');
  Assert.AreEqual(2, LLog.Entries.Count);
end;

procedure TTestD3GameScriptHost.LaStampaDiDebugSenzaDeveloperNonDovrebbeScrivereNulla;
var
  LLog: TIdLibLogRecorder;
  LLogRef: IIdLibLog;
  LHost: TD3ScriptHost;
  LHostRef: IDoomScriptHost;
begin
  LLog := TIdLibLogRecorder.Create;
  LLogRef := LLog;
  LHost := TD3ScriptHost.Create(nil, TD3GameLogPrinter.Create(LLogRef));
  LHostRef := LHost;
  LHost.DebugPrintf('qualcosa');
  Assert.AreEqual(0, LLog.Entries.Count);
end;

procedure TTestD3GameScriptHost.UnoScriptDovrebbeAspettareIlTempoDellOrologioEEstrarreDalGioco;
var
  LLog: TIdLibLogRecorder;
  LLogRef: IIdLibLog;
  LFiles: TIdLibMemoryFileSystem;
  LFilesRef: IIdLibFileSystem;
  LMachine: TDoomScriptMachine;
  LExpected: TIdRandom;

  function Printed: Boolean;
  var
    LEntry: string;
  begin
    Result := False;
    for LEntry in LLog.Entries do
      if LEntry.Contains('after wait') then
        Exit(True);
  end;

begin
  LLog := TIdLibLogRecorder.Create;
  LLogRef := LLog;
  LFiles := TIdLibMemoryFileSystem.Create;
  LFilesRef := LFiles;
  LFiles.SetFile(SScriptName, SScript);
  // the compiler reads the default definitions first, as the original: the script declares its own events
  LFiles.SetFile('script/doom_defs.script', '// nothing'#10);
  FRig.Game.SetRandomSeed(0);
  FHost.SetTime(0);
  LMachine := TDoomScriptFactory.CreateMachine(FHostRef, nil, LLogRef, LFilesRef);
  try
    LMachine.ScriptProgram.Startup(SScriptName);
    LMachine.CreateThread(LMachine.ScriptProgram.FindFunction('main')).Start;
    FHost.SetTime(48);
    LMachine.ServiceEvents;
    Assert.IsFalse(Printed);
    FHost.SetTime(64);
    LMachine.ServiceEvents;
    Assert.IsTrue(Printed);
  finally
    LMachine.Free;
  end;
  // the script took one number from the generator of the game
  LExpected := TIdRandom.Create(0);
  LExpected.RandomFloat;
  Assert.IsTrue(LExpected.CRandomFloat = FRig.Game.CRandomFloat);
end;

end.
