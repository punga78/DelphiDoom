{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the threading library - the exceptions                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Threading.Types;

{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('threading')]
  TTestThreadingTypes = class(TObject)
  public
    [Test]
    procedure DovrebbeTenereClasseEMessaggioDellEccezioneOriginale;
    [Test]
    procedure DovrebbeMettereClasseEMessaggioNelTesto;
    [Test]
    procedure DovrebbeEssereUnErroreDellaLibreria;
    [Test]
    procedure DovrebbeMettereProceduraEParametroDelLavoroNelTesto;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Threading.Types;

const
  SShortClassName = 'E';
  SShortMessage = 'm';

procedure TTestThreadingTypes.DovrebbeTenereClasseEMessaggioDellEccezioneOriginale;
var
  LError: EWorkerJobException;
begin
  LError := EWorkerJobException.Create('EAccessViolation', 'nowhere');
  try
    Assert.AreEqual('EAccessViolation', LError.OriginalClassName);
    Assert.AreEqual('nowhere', LError.OriginalMessage);
  finally
    LError.Free;
  end;
end;

procedure TTestThreadingTypes.DovrebbeMettereClasseEMessaggioNelTesto;
var
  LError: EWorkerJobException;
begin
  LError := EWorkerJobException.Create('EAccessViolation', 'nowhere');
  try
    Assert.IsTrue(Pos('EAccessViolation', LError.Message) > 0, LError.Message);
    Assert.IsTrue(Pos('nowhere', LError.Message) > 0, LError.Message);
  finally
    LError.Free;
  end;
end;

procedure TTestThreadingTypes.DovrebbeEssereUnErroreDellaLibreria;
begin
  Assert.WillRaiseDescendant(
    procedure
    begin
      raise EWorkerJobException.Create(SShortClassName, SShortMessage);
    end, EThreadingException);
end;

procedure TTestThreadingTypes.DovrebbeMettereProceduraEParametroDelLavoroNelTesto;
const
  JOB_PROC = $006FD3DA;
  JOB_PARAMETER = $00123450;
var
  LError: EWorkerJobException;
begin
  LError := EWorkerJobException.Create('EAccessViolation', 'nowhere', Pointer(JOB_PROC), Pointer(JOB_PARAMETER));
  try
    Assert.IsTrue(Pos(Format('%p', [Pointer(JOB_PROC)]), LError.Message) > 0, LError.Message);
    Assert.IsTrue(Pos(Format('%p', [Pointer(JOB_PARAMETER)]), LError.Message) > 0, LError.Message);
    Assert.IsTrue(Pos('nowhere', LError.Message) > 0, LError.Message);
    Assert.AreEqual(NativeInt(JOB_PROC), NativeInt(LError.JobProc));
    Assert.AreEqual(NativeInt(JOB_PARAMETER), NativeInt(LError.JobParameter));
  finally
    LError.Free;
  end;
end;

end.
