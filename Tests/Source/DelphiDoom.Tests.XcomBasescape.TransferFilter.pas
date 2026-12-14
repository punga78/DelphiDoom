{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom basescape library - the filter of the    }
{  rows of the transfers (issue 213)                                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later)              }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomBasescape.TransferFilter;

interface

uses
  DUnitX.TestFramework, DelphiDoom.XcomBasescape.TransferFilter;

type
  [TestFixture]
  [Category('xcom-basescape')]
  TTestXcomTransferFilter = class(TObject)
  strict private
    FFilter: TXcomTransferFilter;
  public
    /// <summary>A new filter</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the filter</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>At the start everything is shown, as in OpenXcom</summary>
    [Test]
    procedure DovrebbeMostrareTuttoAllInizio;
    /// <summary>The second filter shows what the destination does not have</summary>
    [Test]
    procedure DovrebbeMostrareCioCheMancaADestinazione;
    /// <summary>The third filter shows what is chosen</summary>
    [Test]
    procedure DovrebbeMostrareSoloCioCheSiEScelto;
    /// <summary>After the last filter everything is shown again</summary>
    [Test]
    procedure DovrebbeTornareATuttoDopoLUltimo;
  end;

implementation

procedure TTestXcomTransferFilter.Setup;
begin
  FFilter := TXcomTransferFilter.Create;
end;

procedure TTestXcomTransferFilter.TearDown;
begin
  FFilter.Free;
end;

procedure TTestXcomTransferFilter.DovrebbeMostrareTuttoAllInizio;
begin
  Assert.AreEqual('', FFilter.Caption);
  Assert.IsTrue(FFilter.Accepts(5, 0));
  Assert.IsTrue(FFilter.Accepts(0, 0));
end;

procedure TTestXcomTransferFilter.DovrebbeMostrareCioCheMancaADestinazione;
begin
  FFilter.Next;
  Assert.AreEqual('NEW THERE', FFilter.Caption);
  Assert.IsTrue(FFilter.Accepts(0, 0));
  Assert.IsFalse(FFilter.Accepts(5, 0));
  Assert.IsTrue(FFilter.Accepts(5, 1), 'quello scelto resta in vista');
end;

procedure TTestXcomTransferFilter.DovrebbeMostrareSoloCioCheSiEScelto;
begin
  FFilter.Next;
  FFilter.Next;
  Assert.AreEqual('CHOSEN', FFilter.Caption);
  Assert.IsFalse(FFilter.Accepts(0, 0));
  Assert.IsTrue(FFilter.Accepts(5, 1));
end;

procedure TTestXcomTransferFilter.DovrebbeTornareATuttoDopoLUltimo;
begin
  FFilter.Next;
  FFilter.Next;
  FFilter.Next;
  Assert.IsTrue(FFilter.Mode = TXcomTransferFilter.TMode.fmAll);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomTransferFilter);

end.
