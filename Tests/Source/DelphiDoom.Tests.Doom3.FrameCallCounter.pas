{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 program - the calls of the recorded frames  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.FrameCallCounter;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('doom3')]
  TTestDoom3FrameCallCounter = class(TObject)
  public
    [Test]
    procedure DovrebbeRifiutareIlRegistratoreNil;
    [Test]
    procedure DovrebbeContareChiamateEDisegniDiOgniFotogramma;
    [Test]
    procedure DovrebbeDareLaSommaDellaRigaFrame;
    [Test]
    procedure DovrebbeTogliereSoloLeCoordinateAliasDelleInterazioni;
    [Test]
    procedure DovrebbeIgnorareLeChiamateFuoriDaUnFotogramma;
  end;

implementation

uses
  System.SysUtils,
  System.Classes,
  DelphiDoom.OpenGl.Recorder.Intf,
  DelphiDoom.OpenGl.Recorder.CallRecorder,
  DelphiDoom.OpenGl.Recorder.Fnv,
  DelphiDoom.Doom3.RecordedFrame.Types,
  DelphiDoom.Doom3.FrameCallCounter;

const
  SInteraction = 'glDrawElements($0004,3,$1405,h:1/12,vertex=h:2/36,texcoord=h:3/24,attrib8=h:4/24)';
  SDepth = 'glDrawElements($0004,3,$1405,h:1/12,vertex=h:2/36,texcoord=h:3/24)';

{ TTestDoom3FrameCallCounter }

procedure TTestDoom3FrameCallCounter.DovrebbeRifiutareIlRegistratoreNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3FrameCallCounter.Create(nil);
    end, EArgumentNilException);
end;

procedure TTestDoom3FrameCallCounter.DovrebbeContareChiamateEDisegniDiOgniFotogramma;
var
  LStream: TMemoryStream;
  LCounter: TD3FrameCallCounter;
  LRecorder: IGlCallRecorder;
  LFrames: TArray<TD3RecordedFrame>;
begin
  LStream := TMemoryStream.Create;
  try
    LCounter := TD3FrameCallCounter.Create(TGlCallRecorder.Create(LStream));
    LRecorder := LCounter;
    LRecorder.BeginFrame;
    LRecorder.Call('glEnable($0B71)');
    LRecorder.Call(SDepth);
    LRecorder.Call(SInteraction);
    LRecorder.EndFrame('frame 1');
    LRecorder.BeginFrame;
    LRecorder.Call('glEnable($0B71)');
    LRecorder.EndFrame('frame 2');
    LFrames := LCounter.Frames;
    Assert.AreEqual(2, Integer(Length(LFrames)));
    Assert.AreEqual('frame 1', LFrames[0].Name);
    Assert.AreEqual(3, LFrames[0].Calls);
    Assert.AreEqual(2, LFrames[0].Draws);
    Assert.AreEqual(1, LFrames[1].Calls);
    Assert.AreEqual(0, LFrames[1].Draws);
    Assert.AreEqual(2, LRecorder.FrameCount);
    LRecorder := nil;
  finally
    LStream.Free;
  end;
end;

procedure TTestDoom3FrameCallCounter.DovrebbeDareLaSommaDellaRigaFrame;
var
  LStream: TStringStream;
  LCounter: TD3FrameCallCounter;
  LRecorder: IGlCallRecorder;
  LFrame: TD3RecordedFrame;
begin
  LStream := TStringStream.Create('', TEncoding.ASCII);
  try
    LCounter := TD3FrameCallCounter.Create(TGlCallRecorder.Create(LStream));
    LRecorder := LCounter;
    LRecorder.BeginFrame;
    LRecorder.Call('glEnable($0B71)');
    LRecorder.Call(SDepth);
    LRecorder.EndFrame('f');
    LFrame := LCounter.Frames[0];
    // the same FNV-1a as the FRAME line of TGlCallRecorder
    Assert.IsTrue(LStream.DataString.Contains('sum=' + TGlFnv.ToHex(LFrame.Hash)), LStream.DataString);
    Assert.AreEqual(TGlFnv.ToHex(LFrame.Hash), TGlFnv.ToHex(LFrame.StableHash), 'no interaction');
    Assert.AreEqual(TGlFnv.ToHex(TGlFnv.UpdateText(TGlFnv.Start, 'glEnable'#10'glDrawElements'#10)),
      TGlFnv.ToHex(LFrame.NameHash));
    LRecorder := nil;
  finally
    LStream.Free;
  end;
end;

procedure TTestDoom3FrameCallCounter.DovrebbeTogliereSoloLeCoordinateAliasDelleInterazioni;
begin
  Assert.AreEqual('glDrawElements($0004,3,$1405,h:1/12,vertex=h:2/36,attrib8=h:4/24)',
    TD3FrameCallCounter.WithoutAliasedTexCoord(SInteraction));
  Assert.AreEqual(SDepth, TD3FrameCallCounter.WithoutAliasedTexCoord(SDepth));
  Assert.AreEqual('glTexCoordPointer(2,$1406,60,ptr)',
    TD3FrameCallCounter.WithoutAliasedTexCoord('glTexCoordPointer(2,$1406,60,ptr)'));
end;

procedure TTestDoom3FrameCallCounter.DovrebbeIgnorareLeChiamateFuoriDaUnFotogramma;
var
  LStream: TMemoryStream;
  LCounter: TD3FrameCallCounter;
  LRecorder: IGlCallRecorder;
begin
  LStream := TMemoryStream.Create;
  try
    LCounter := TD3FrameCallCounter.Create(TGlCallRecorder.Create(LStream));
    LRecorder := LCounter;
    LRecorder.Call('glEnable($0B71)');
    LRecorder.BeginFrame;
    LRecorder.DiscardFrame;
    Assert.AreEqual(0, Integer(Length(LCounter.Frames)));
    Assert.AreEqual(Int64(0), LStream.Size);
    LRecorder := nil;
  finally
    LStream.Free;
  end;
end;

end.
