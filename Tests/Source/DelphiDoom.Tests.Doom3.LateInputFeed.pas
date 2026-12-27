{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 program - a source of input events given    }
{  after the engine is made                                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.LateInputFeed;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Host.InputFeed.Intf, DelphiDoom.Doom3.LateInputFeed;

type
  [TestFixture]
  [Category('Doom3')]
  TTestDoom3LateInputFeed = class
  strict private
    FLate: TD3LateInputFeed;
    FLateRef: ID3InputFeed;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeEssereVuotaPrimaDiAttach;
    [Test]
    procedure DovrebbeDareGliEventiDellaSorgenteAttaccata;
    [Test]
    procedure DovrebbeRilasciareLaSorgenteConDetach;
    [Test]
    procedure DovrebbeRifiutareUnaSorgenteNil;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Host.InputFeed.Types, DelphiDoom.D3Host.RecordedInput;

type
  /// <summary>A source that says when it is released</summary>
  TReleasedFeed = class(TInterfacedObject, ID3InputFeed)
  strict private
    FReleased: PBoolean;
  public
    constructor Create(const AReleased: PBoolean);
    destructor Destroy; override;
    function Poll(const AFrame: Integer): TArray<TD3InputEvent>;
  end;

constructor TReleasedFeed.Create(const AReleased: PBoolean);
begin
  inherited Create;
  FReleased := AReleased;
end;

destructor TReleasedFeed.Destroy;
begin
  FReleased^ := True;
  inherited Destroy;
end;

function TReleasedFeed.Poll(const AFrame: Integer): TArray<TD3InputEvent>;
begin
  Result := [TD3InputEvent.Make(AFrame, iekMouseMove, 1, 1)];
end;

{ TTestDoom3LateInputFeed }

procedure TTestDoom3LateInputFeed.Setup;
begin
  FLate := TD3LateInputFeed.Create;
  FLateRef := FLate;
end;

procedure TTestDoom3LateInputFeed.TearDown;
begin
  FLateRef := nil;
  FLate := nil;
end;

procedure TTestDoom3LateInputFeed.DovrebbeEssereVuotaPrimaDiAttach;
begin
  Assert.IsFalse(FLate.Attached);
  Assert.AreEqual(0, Integer(Length(FLateRef.Poll(1))));
end;

procedure TTestDoom3LateInputFeed.DovrebbeDareGliEventiDellaSorgenteAttaccata;
var
  LEvents: TArray<TD3InputEvent>;
begin
  FLate.Attach(TD3RecordedInput.Create([TD3InputEvent.Make(1, iekKey, 97, 1)]));
  Assert.IsTrue(FLate.Attached);
  LEvents := FLateRef.Poll(4);
  Assert.AreEqual(1, Integer(Length(LEvents)));
  Assert.AreEqual(97, LEvents[0].Value);
end;

procedure TTestDoom3LateInputFeed.DovrebbeRilasciareLaSorgenteConDetach;
var
  LReleased: Boolean;
begin
  LReleased := False;
  FLate.Attach(TReleasedFeed.Create(@LReleased));
  Assert.AreEqual(1, Integer(Length(FLateRef.Poll(1))));
  FLate.Detach;
  Assert.IsTrue(LReleased, 'the devices go with Detach, before the window');
  Assert.IsFalse(FLate.Attached);
  Assert.AreEqual(0, Integer(Length(FLateRef.Poll(2))));
end;

procedure TTestDoom3LateInputFeed.DovrebbeRifiutareUnaSorgenteNil;
begin
  Assert.WillRaise(
    procedure
    begin
      FLate.Attach(nil);
    end, EArgumentNilException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestDoom3LateInputFeed);

end.
