{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the GL calls of the mega textures }
{  on the recording device                                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.MegaTextureGl;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DUnitX.TestFramework,
  DelphiDoom.D3Backend.Factory,
  DelphiDoom.D3Backend.MegaTextureGl.Intf,
  DelphiDoom.Tests.D3Backend.FakeRecorder;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendMegaTextureGl = class(TObject)
  strict private
    FRecorder: TTestD3BackendRecorder;
    FRecorderReference: IInterface;
    FFactory: TD3BackendFactory;
    FGl: ID3MegaTextureGl;
    function LinesStartingWith(const APrefix: string): Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRegistrareITileConLImprontaDeiPixel;
    [Test]
    procedure DovrebbeRegistrareIParametriDelProgrammaDeiVertici;
    [Test]
    procedure DovrebbeCambiareUnitaESlegareAttraversoLoStato;
    [Test]
    procedure DovrebbeRifiutareLeDipendenzeNil;
  end;

implementation

uses
  System.Classes,
  System.SysUtils,
  DelphiDoom.Logging.Intf,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.Settings,
  DelphiDoom.D3Backend.DrawSettings,
  DelphiDoom.D3Backend.RecordingGlDevice,
  DelphiDoom.D3Backend.MegaTexture.Types,
  DelphiDoom.D3Backend.MegaTextureGl,
  DelphiDoom.Tests.D3Backend.FakeLog;

{ TTestD3BackendMegaTextureGl }

procedure TTestD3BackendMegaTextureGl.Setup;
var
  LLog: ILog;
begin
  FRecorder := TTestD3BackendRecorder.Create;
  FRecorderReference := FRecorder;
  LLog := TTestD3BackendLog.Create;
  FFactory := TD3BackendFactory.Create(TD3RecordingGlDevice.Create(FRecorder), TD3BackendSettings.Create,
    TD3BackendDrawSettings.Create, LLog, TD3GlConfig.Make(640, 480, 8, 16));
  FGl := TD3MegaTextureGl.Create(TD3RecordingGlDevice.Create(FRecorder), FFactory.State);
end;

procedure TTestD3BackendMegaTextureGl.TearDown;
begin
  FGl := nil;
  FFactory.Free;
  FRecorderReference := nil;
end;

function TTestD3BackendMegaTextureGl.LinesStartingWith(const APrefix: string): Integer;
var
  LLine: string;
begin
  Result := 0;
  for LLine in FRecorder.Lines do
    if LLine.StartsWith(APrefix) then
      Inc(Result);
end;

procedure TTestD3BackendMegaTextureGl.DovrebbeRegistrareITileConLImprontaDeiPixel;
var
  LFirst, LSecond: TBytes;
begin
  SetLength(LFirst, 16 * 16 * 4);
  FillChar(LFirst[0], Length(LFirst), 7);
  LSecond := Copy(LFirst);
  LSecond[100] := 8;
  FGl.TexSubImage2D(3, 16, 32, 16, @LFirst[0]);
  FGl.TexSubImage2D(3, 16, 32, 16, @LSecond[0]);
  FGl.TexSubImage2D(3, 16, 32, 16, @LFirst[0]);
  Assert.AreEqual(3, LinesStartingWith('glTexSubImage2D'));
  // the recorder keeps the hash of the pixels, not their address
  Assert.AreNotEqual(FRecorder.Lines[0], FRecorder.Lines[1]);
  Assert.AreEqual(FRecorder.Lines[0], FRecorder.Lines[2]);
end;

procedure TTestD3BackendMegaTextureGl.DovrebbeRegistrareIParametriDelProgrammaDeiVertici;
var
  LParameters: TD3MegaTextureParms;
begin
  LParameters[0] := -2;
  LParameters[1] := -2;
  LParameters[2] := 0;
  LParameters[3] := 1;
  FGl.VertexProgramLocalParameter(6, LParameters);
  LParameters[2] := 3;
  FGl.VertexProgramLocalParameter(6, LParameters);
  Assert.AreEqual(2, LinesStartingWith('glProgramLocalParameter4fvARB'));
  Assert.AreNotEqual(FRecorder.Lines[0], FRecorder.Lines[1]);
end;

procedure TTestD3BackendMegaTextureGl.DovrebbeCambiareUnitaESlegareAttraversoLoStato;
begin
  FGl.SelectTexture(5);
  Assert.AreEqual(5, FFactory.State.CurrentTextureUnit);
  Assert.IsTrue(FRecorder.Lines.Count > 0);
  // GL_SelectTexture does nothing for the current unit
  FRecorder.Lines.Clear;
  FGl.SelectTexture(5);
  Assert.AreEqual(0, FRecorder.Lines.Count);
  // BindNull of a unit without a texture kind does nothing either (idImageManager::BindNull)
  FGl.BindNull;
  Assert.AreEqual(5, FFactory.State.CurrentTextureUnit);
end;

procedure TTestD3BackendMegaTextureGl.DovrebbeRifiutareLeDipendenzeNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3MegaTextureGl.Create(nil, FFactory.State);
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3MegaTextureGl.Create(TD3RecordingGlDevice.Create(FRecorder), nil);
    end, EArgumentNilException);
end;

end.
