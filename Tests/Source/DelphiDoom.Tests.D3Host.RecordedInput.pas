{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 host library - recorded input events        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Host.RecordedInput;

{$I DelphiDoom.D3Host.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('D3Host')]
  TTestD3HostRecordedInput = class
  public
    [Test]
    procedure DovrebbeDareGliEventiFinoAlFotogrammaChiesto;
    [Test]
    procedure DovrebbeDareInsiemeGliEventiDiUnFotogrammaSaltato;
    [Test]
    procedure DovrebbeNonDareNullaSenzaEventi;
  end;

implementation

uses
  DelphiDoom.D3Host.InputFeed.Types, DelphiDoom.D3Host.InputFeed.Intf, DelphiDoom.D3Host.InputEventFile,
  DelphiDoom.D3Host.RecordedInput;

procedure TTestD3HostRecordedInput.DovrebbeDareGliEventiFinoAlFotogrammaChiesto;
var
  LRecorded: TD3RecordedInput;
  LFeed: ID3InputFeed;
begin
  LRecorded := TD3RecordedInput.Create(TD3InputEventFile.Parse('1 key w down'#10'1 key a down'#10'3 key w up'#10));
  LFeed := LRecorded;
  Assert.AreEqual(2, Integer(Length(LFeed.Poll(1))));
  Assert.AreEqual(0, Integer(Length(LFeed.Poll(1))));
  Assert.AreEqual(0, Integer(Length(LFeed.Poll(2))));
  Assert.AreEqual(1, Integer(Length(LFeed.Poll(3))));
  Assert.AreEqual(3, LRecorded.Delivered);
  Assert.AreEqual(3, LRecorded.Count);
end;

procedure TTestD3HostRecordedInput.DovrebbeDareInsiemeGliEventiDiUnFotogrammaSaltato;
var
  LFeed: ID3InputFeed;
  LEvents: TArray<TD3InputEvent>;
begin
  LFeed := TD3RecordedInput.Create(TD3InputEventFile.Parse('2 key w down'#10'4 key w up'#10'9 key a down'#10));
  LEvents := LFeed.Poll(5);
  Assert.AreEqual(2, Integer(Length(LEvents)));
  Assert.AreEqual(4, LEvents[1].Frame);
  Assert.AreEqual(1, Integer(Length(LFeed.Poll(100))));
end;

procedure TTestD3HostRecordedInput.DovrebbeNonDareNullaSenzaEventi;
var
  LFeed: ID3InputFeed;
begin
  LFeed := TD3RecordedInput.Create(nil);
  Assert.AreEqual(0, Integer(Length(LFeed.Poll(1000))));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3HostRecordedInput);

end.
