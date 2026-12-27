{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 program - several sources of input events   }
{  as one                                                                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.InputFeedChain;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Doom3')]
  TTestDoom3InputFeedChain = class
  public
    [Test]
    procedure DovrebbeDareGliEventiDelleSorgentiNellOrdine;
    [Test]
    procedure DovrebbeRifiutareUnaSorgenteNil;
    [Test]
    procedure DovrebbeEssereVuotaSenzaSorgenti;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Host.InputFeed.Types, DelphiDoom.D3Host.InputFeed.Intf,
  DelphiDoom.D3Host.RecordedInput, DelphiDoom.Doom3.InputFeedChain;

function PollText(const AFeed: ID3InputFeed; const AFrame: Integer): string;
var
  LEvent: TD3InputEvent;
begin
  Result := '';
  for LEvent in AFeed.Poll(AFrame) do
    Result := Result + Format('%d:%d:%d ', [LEvent.Frame, Ord(LEvent.Kind), LEvent.Value]);
  Result := Trim(Result);
end;

procedure TTestDoom3InputFeedChain.DovrebbeDareGliEventiDelleSorgentiNellOrdine;
var
  LFeed: ID3InputFeed;
begin
  LFeed := TD3InputFeedChain.Create([
    TD3RecordedInput.Create([TD3InputEvent.Make(1, iekKey, 97, 1), TD3InputEvent.Make(2, iekKey, 98, 1)]),
    TD3RecordedInput.Create([TD3InputEvent.Make(1, iekChar, 97)])]);
  Assert.AreEqual('1:0:97 1:1:97', PollText(LFeed, 1));
  Assert.AreEqual('2:0:98', PollText(LFeed, 2));
  Assert.AreEqual('', PollText(LFeed, 3));
end;

procedure TTestDoom3InputFeedChain.DovrebbeRifiutareUnaSorgenteNil;
begin
  Assert.WillRaise(
    procedure
    var
      LFeed: ID3InputFeed;
    begin
      LFeed := TD3InputFeedChain.Create([TD3RecordedInput.Create([]), nil]);
    end, EArgumentNilException);
end;

procedure TTestDoom3InputFeedChain.DovrebbeEssereVuotaSenzaSorgenti;
var
  LFeed: ID3InputFeed;
begin
  LFeed := TD3InputFeedChain.Create([]);
  Assert.AreEqual('', PollText(LFeed, 1));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestDoom3InputFeedChain);

end.
