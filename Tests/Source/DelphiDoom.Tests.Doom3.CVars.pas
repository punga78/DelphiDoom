{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 headless program - the cvars of the engine  }
{                                                                              }
{  A real cvar system with a recorder as log.                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.CVars;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Doom3')]
  TTestD3EngineCVars = class
  public
    [Test]
    procedure DovrebbeRegistrareICvarDaArchiviareConIlBit17;
  end;

implementation

uses
  DelphiDoom.IdLib.Core.Intf, DelphiDoom.Console.IdTech4.Factory, DelphiDoom.Console.CVar.Types,
  DelphiDoom.Console.CVar.Variable, DelphiDoom.Doom3.CVars, DelphiDoom.Tests.IdLib.Fakes;

procedure TTestD3EngineCVars.DovrebbeRegistrareICvarDaArchiviareConIlBit17;
var
  LConsole: TIdTech4Console;
  LCVars: TD3EngineCVars;
  LCVarsRef: IInterface;
  LLog: IIdLibLog;
  LVariable: TCVar;
begin
  LLog := TIdLibLogRecorder.Create;
  LConsole := TIdTech4Console.Create(LLog);
  try
    LConsole.Init;
    LCVars := TD3EngineCVars.Create(LConsole.CVars);
    LCVarsRef := LCVars;
    LCVars.RegisterEngineCVars('base', 'save');
    LVariable := LConsole.CVars.Find('in_yawspeed');
    Assert.IsNotNull(LVariable);
    Assert.AreNotEqual(0, LVariable.Flags and CVAR_ARCHIVE, 'archivio');
    Assert.AreEqual(0, LVariable.Flags and CVAR_GUI, 'non e'' un cvar della gui');
    LCVarsRef := nil;
    LConsole.Shutdown;
  finally
    LConsole.Free;
  end;
end;

end.
