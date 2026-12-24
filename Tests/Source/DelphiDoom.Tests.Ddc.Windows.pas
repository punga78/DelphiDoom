{******************************************************************************}
{                                                                              }
{  DelphiDoom: test degli adattatori di Windows di ddc (DUnitX)                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Ddc.Windows;

{$I ..\..\Framework\Scripting\PascalScript\PascalScriptCodegen.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  ddc_base,
  DelphiDoom.Ddc.LibraryApi.Intf,
  DelphiDoom.Ddc.LibraryApi.Windows,
  DelphiDoom.Ddc.Console.Intf,
  DelphiDoom.Ddc.Console.Windows,
  DelphiDoom.Ddc.ScriptCompiler.Intf,
  DelphiDoom.Ddc.ScriptCompiler.Dll;

type
  [TestFixture]
  [Category('Ddc')]
  TTestDdcWindowsAdapters = class
  public
    [Test]
    procedure DovrebbeCaricareUnaDllDiSistemaETrovarneUnaFunzione;
    [Test]
    procedure DovrebbeDareZeroPerUnaDllCheNonEsiste;
    [Test]
    procedure DovrebbeTornareSulleFunzioniDiWindowsSenzaConfigurazione;
    [Test]
    procedure DovrebbeScrivereUnaRigaSullaConsole;
    [Test]
    procedure DovrebbeAttendereFinoAlTastoPremuto;
  end;

implementation

procedure TTestDdcWindowsAdapters.DovrebbeCaricareUnaDllDiSistemaETrovarneUnaFunzione;
var
  LApi: IDdcLibraryApi;
  LModule: HMODULE;
begin
  LApi := TDdcWindowsLibraryApi.Create;

  LModule := LApi.LoadLibrary('kernel32.dll');

  Assert.IsTrue(LModule <> 0);
  Assert.IsTrue(Assigned(LApi.GetProcAddress(LModule, 'GetTickCount')));
  Assert.IsFalse(Assigned(LApi.GetProcAddress(LModule, 'FunzioneCheNonEsiste')));
  Assert.IsTrue(LApi.FreeLibrary(LModule));
end;

procedure TTestDdcWindowsAdapters.DovrebbeDareZeroPerUnaDllCheNonEsiste;
var
  LApi: IDdcLibraryApi;
begin
  LApi := TDdcWindowsLibraryApi.Create;

  Assert.IsTrue(LApi.LoadLibrary('ddc_nonesiste.dll') = 0);
end;

// passa anche dal compilatore di libreria usato da ddc.exe
procedure TTestDdcWindowsAdapters.DovrebbeTornareSulleFunzioniDiWindowsSenzaConfigurazione;
var
  LCompiler: IDdcScriptCompiler;
  LPCode, LMessages: string;
begin
  TDdcLibraryRoutines.Configure(nil);
  LCompiler := TDdcLibraryScriptCompiler.Create;

  Assert.IsFalse(LCompiler.Compile('nonesiste', 'x', LPCode, LMessages));
  Assert.AreEqual('ERROR: ddc_nonesiste.dll not found.', LMessages);
end;

procedure TTestDdcWindowsAdapters.DovrebbeScrivereUnaRigaSullaConsole;
var
  LConsole: IDdcConsole;
begin
  LConsole := TDdcWindowsConsole.Create;

  Assert.WillNotRaise(
    procedure
    begin
      LConsole.WriteLine('riga di prova di ddc');
    end);
end;

procedure TTestDdcWindowsAdapters.DovrebbeAttendereFinoAlTastoPremuto;
var
  LConsole: IDdcConsole;
  LReads: Integer;
begin
  LReads := 0;
  LConsole := TDdcWindowsConsole.Create(
    function(AKey: Integer): SmallInt
    begin
      Inc(LReads);
      // il tasto 13 risulta premuto solo al secondo giro
      if (AKey = 13) and (LReads > 512) then
        Result := 1
      else
        Result := 0;
    end);

  LConsole.WaitForKey;

  Assert.AreEqual(540, LReads);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestDdcWindowsAdapters);

end.
