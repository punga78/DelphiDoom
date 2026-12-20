{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the answers of a quiet driver     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.GlDriverAnswers;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendGlDriverAnswers = class(TObject)
  public
    [Test]
    procedure DovrebbeRispondereComeUnDriverSenzaErrori;
    [Test]
    procedure DovrebbeDareLeRisposteInCodaPerNome;
  end;

implementation

uses
  DelphiDoom.D3Backend.Programs.Types,
  DelphiDoom.D3Backend.GlDriverAnswers;

{ TTestD3BackendGlDriverAnswers }

procedure TTestD3BackendGlDriverAnswers.DovrebbeRispondereComeUnDriverSenzaErrori;
var
  LAnswers: TD3GlDriverAnswers;
begin
  LAnswers := TD3GlDriverAnswers.Create;
  try
    Assert.AreEqual(Cardinal(0), LAnswers.NextError);
    Assert.AreEqual(-1, LAnswers.NextInteger(D3_GL_PROGRAM_ERROR_POSITION));
    Assert.AreEqual(0, LAnswers.NextInteger($0D33));
    Assert.AreEqual(AnsiString(''), LAnswers.NextString(D3_GL_PROGRAM_ERROR_STRING));
    Assert.AreEqual(Cardinal(1), LAnswers.NextTexture);
    Assert.AreEqual(Cardinal(2), LAnswers.NextTexture);
  finally
    LAnswers.Free;
  end;
end;

procedure TTestD3BackendGlDriverAnswers.DovrebbeDareLeRisposteInCodaPerNome;
var
  LAnswers: TD3GlDriverAnswers;
begin
  LAnswers := TD3GlDriverAnswers.Create;
  try
    LAnswers.QueueError(D3_GL_INVALID_OPERATION);
    LAnswers.QueueError(0);
    LAnswers.QueueInteger(D3_GL_PROGRAM_ERROR_POSITION, 12);
    LAnswers.QueueInteger($0D33, 2048);
    LAnswers.QueueString(D3_GL_PROGRAM_ERROR_STRING, 'bad');
    Assert.AreEqual(Cardinal(D3_GL_INVALID_OPERATION), LAnswers.NextError);
    Assert.AreEqual(Cardinal(0), LAnswers.NextError);
    Assert.AreEqual(2048, LAnswers.NextInteger($0D33));
    Assert.AreEqual(12, LAnswers.NextInteger(D3_GL_PROGRAM_ERROR_POSITION));
    Assert.AreEqual(-1, LAnswers.NextInteger(D3_GL_PROGRAM_ERROR_POSITION));
    Assert.AreEqual(AnsiString('bad'), LAnswers.NextString(D3_GL_PROGRAM_ERROR_STRING));
    Assert.AreEqual(AnsiString(''), LAnswers.NextString(D3_GL_PROGRAM_ERROR_STRING));
  finally
    LAnswers.Free;
  end;
end;

end.
