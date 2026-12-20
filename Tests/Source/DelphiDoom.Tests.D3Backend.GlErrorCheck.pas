{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the pending errors of GL          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.GlErrorCheck;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendGlErrorCheck = class(TObject)
  public
    [Test]
    procedure DovrebbeFermarsiAlPrimoNessunErrore;
    [Test]
    procedure DovrebbeLeggereAlPiuDieciErrori;
    [Test]
    procedure DovrebbeTacereConIgnoreGlErrors;
  end;

implementation

uses
  System.Classes,
  DelphiDoom.Logging.Intf,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.GlDriverAnswers,
  DelphiDoom.D3Backend.GlErrorCheck,
  DelphiDoom.D3Backend.RecordingGlDevice,
  DelphiDoom.Tests.D3Backend.FakeRecorder,
  DelphiDoom.Tests.D3Backend.LineLog;

procedure CheckWith(const AErrors: array of Cardinal; const AIgnore: Boolean; out ACalls, APrinted: Integer;
  out AFirst: string);
var
  LRecorder: TTestD3BackendRecorder;
  LRecorderReference: IInterface;
  LAnswers: TD3GlDriverAnswers;
  LDevice: ID3GlDevice;
  LLines: TStringList;
  LError: Cardinal;
begin
  LRecorder := TTestD3BackendRecorder.Create;
  LRecorderReference := LRecorder;
  LAnswers := TD3GlDriverAnswers.Create;
  LDevice := TD3RecordingGlDevice.Create(LRecorder, LAnswers);
  for LError in AErrors do
    LAnswers.QueueError(LError);
  LLines := TStringList.Create;
  try
    TD3GlErrorCheck.Check(LDevice, TTestD3BackendLineLog.Create(LLines), AIgnore);
    ACalls := LRecorder.Lines.Count;
    APrinted := LLines.Count;
    if LLines.Count > 0 then
      AFirst := LLines[0]
    else
      AFirst := '';
  finally
    LLines.Free;
  end;
end;

{ TTestD3BackendGlErrorCheck }

procedure TTestD3BackendGlErrorCheck.DovrebbeFermarsiAlPrimoNessunErrore;
var
  LCalls, LPrinted: Integer;
  LFirst: string;
begin
  CheckWith([$0502, $0500], False, LCalls, LPrinted, LFirst);
  Assert.AreEqual(3, LCalls);
  Assert.AreEqual(2, LPrinted);
  Assert.AreEqual('PRINTF GL_CheckErrors: GL_INVALID_OPERATION', LFirst);
end;

procedure TTestD3BackendGlErrorCheck.DovrebbeLeggereAlPiuDieciErrori;
var
  LCalls, LPrinted: Integer;
  LFirst: string;
begin
  CheckWith([7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7], False, LCalls, LPrinted, LFirst);
  Assert.AreEqual(10, LCalls);
  Assert.AreEqual(10, LPrinted);
  // an error without a name is written as a number
  Assert.AreEqual('PRINTF GL_CheckErrors: 7', LFirst);
end;

procedure TTestD3BackendGlErrorCheck.DovrebbeTacereConIgnoreGlErrors;
var
  LCalls, LPrinted: Integer;
  LFirst: string;
begin
  CheckWith([$0505], True, LCalls, LPrinted, LFirst);
  Assert.AreEqual(2, LCalls);
  Assert.AreEqual(0, LPrinted);
end;

end.
