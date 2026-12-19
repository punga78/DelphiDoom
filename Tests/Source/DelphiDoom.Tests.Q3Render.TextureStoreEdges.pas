{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer library - the texture store on   }
{  the cases of the edges: arguments that are nil, the raw upload of            }
{  RE_StretchRaw, an image that does not load or cannot be made, the missing    }
{  lightmap and the border of the fog image                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Render.TextureStoreEdges;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Logging.Intf, DelphiDoom.Q3Render.Types, DelphiDoom.Q3Render.Intf,
  DelphiDoom.Q3Render.Texture.Types, DelphiDoom.Q3Render.Texture.Intf, DelphiDoom.Q3Render.Texture.Store,
  DelphiDoom.Tests.Q3Render.Support, DelphiDoom.Tests.Q3Render.GlApiFake;

type
  /// <summary>How the fake loader answers every request</summary>
  TLoaderAnswer = (laNotFound, laRaises, laBadPixels);

  // stile-ok: S05 il finto sta con la fixture che lo usa
  /// <summary>A loader that never finds a real image</summary>
  TFakeImageLoader = class(TInterfacedObject, IQ3ImageLoader)
  strict private
    FAnswer: TLoaderAnswer;
  public
    /// <summary>A loader that answers as AAnswer says</summary>
    constructor Create(AAnswer: TLoaderAnswer);
    /// <summary>The answer the loader was made with</summary>
    function Load(const AName: AnsiString; out AImage: TQ3RenderImage): Boolean;
  end;

  [TestFixture]
  [Category('Q3Render')]
  // stile-ok: S05 il finto sta con la fixture che lo usa
  TTestQ3TextureStoreEdges = class
  strict private
    FApi: TQ3FakeGlApi;
    FApiKeeper: IInterface;
    FLog: TCountingLog;
    FLogKeeper: ILog;
    function MakeStore(AAnswer: TLoaderAnswer): IQ3TextureStore;
  public
    [Setup]
    procedure Setup;
    [Test]
    procedure DovrebbeRifiutareUnApiNil;
    [Test]
    procedure DovrebbeRifiutareUnCaricatoreNil;
    [Test]
    procedure DovrebbeCaricareUnaImmagineGrezzaSenzaMipmap;
    [Test]
    procedure DovrebbeCancellareUnaTexturaGrezzaUnaSolaVolta;
    [Test]
    procedure DovrebbeAvvisareSeLImmagineNonSiTrova;
    [Test]
    procedure NonDovrebbeAvvisareSeLImmagineEQuellaDiDefault;
    [Test]
    procedure DovrebbeUsareLImmagineDiDefaultSeIlCaricatoreSollevaUnEccezione;
    [Test]
    procedure DovrebbeUsareLImmagineDiDefaultSeLImmagineNonSiPuoFare;
    [Test]
    procedure DovrebbeUsareLImmagineDiDefaultSeLaLightmapManca;
    [Test]
    procedure DovrebbeUsareLImmagineDiDefaultSeNonCeUnMondo;
    [Test]
    procedure DovrebbeMettereIlBordoBiancoSoloSullaNebbia;
  end;

implementation

const
  SDamagedFile = 'the file is damaged';

{ TFakeImageLoader }

constructor TFakeImageLoader.Create(AAnswer: TLoaderAnswer);
begin
  inherited Create;
  FAnswer := AAnswer;
end;

function TFakeImageLoader.Load(const AName: AnsiString; out AImage: TQ3RenderImage): Boolean;
begin
  AImage := Default(TQ3RenderImage);
  case FAnswer of
    laRaises:
      raise EQ3RenderException.Create(SDamagedFile);
    laBadPixels:
      begin
        // 4 x 4 pixels that should be 64 bytes, and are 3
        AImage.Width := 4;
        AImage.Height := 4;
        SetLength(AImage.Pixels, 3);
        Result := True;
      end;
  else
    Result := False;
  end;
end;

{ TTestQ3TextureStoreEdges }

procedure TTestQ3TextureStoreEdges.Setup;
begin
  FApi := TQ3FakeGlApi.Create;
  FApiKeeper := FApi;
  FLog := TCountingLog.Create;
  FLogKeeper := FLog;
end;

function TTestQ3TextureStoreEdges.MakeStore(AAnswer: TLoaderAnswer): IQ3TextureStore;
begin
  Result := TQ3GlTextureStore.Create(FApi, TFakeImageLoader.Create(AAnswer), FLogKeeper);
end;

procedure TTestQ3TextureStoreEdges.DovrebbeRifiutareUnApiNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3GlTextureStore.Create(nil, TFakeImageLoader.Create(laNotFound));
    end, EArgumentNilException);
end;

procedure TTestQ3TextureStoreEdges.DovrebbeRifiutareUnCaricatoreNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3GlTextureStore.Create(FApi, nil);
    end, EArgumentNilException);
end;

procedure TTestQ3TextureStoreEdges.DovrebbeCaricareUnaImmagineGrezzaSenzaMipmap;
var
  LStore: IQ3TextureStore;
  LRaw: IQ3RawTextureUpload;
begin
  LStore := MakeStore(laNotFound);
  Assert.IsTrue(Supports(LStore, IQ3RawTextureUpload, LRaw));
  LRaw.UploadRaw(5, 2, 2, [$FF0000FF, $FF00FF00, $FFFF0000, $FFFFFFFF]);
  Assert.AreEqual('BindTexture 0DE1 5', FApi.Lines[0]);
  Assert.IsTrue(FApi.Lines[1].StartsWith('TexImage2D 0 3 2x2 '), FApi.Lines[1]);
  // linear in both directions and clamped on both axes
  Assert.AreEqual('TexParameter 2801 2601', FApi.Lines[2]);
  Assert.AreEqual('TexParameter 2800 2601', FApi.Lines[3]);
  Assert.AreEqual('TexParameter 2802 2900', FApi.Lines[4]);
  Assert.AreEqual('TexParameter 2803 2900', FApi.Lines[5]);
  Assert.AreEqual(1, FApi.Count('TexImage2D'), 'one level only');
end;

procedure TTestQ3TextureStoreEdges.DovrebbeCancellareUnaTexturaGrezzaUnaSolaVolta;
var
  LStore: IQ3TextureStore;
  LRaw: IQ3RawTextureUpload;
begin
  LStore := MakeStore(laNotFound);
  Supports(LStore, IQ3RawTextureUpload, LRaw);
  // the same number twice: the image is made again, the number is kept once
  LRaw.UploadRaw(9, 1, 1, [$FF112233]);
  LRaw.UploadRaw(9, 1, 1, [$FF445566]);
  Assert.AreEqual(2, FApi.Count('TexImage2D'));
  LStore.DeleteAll;
  Assert.AreEqual(1, FApi.Count('DeleteTexture'));
  Assert.IsTrue(FApi.Lines.IndexOf('DeleteTexture 9') >= 0);
end;

procedure TTestQ3TextureStoreEdges.DovrebbeAvvisareSeLImmagineNonSiTrova;
begin
  MakeStore(laNotFound).Define(1, 'gfx/none.tga', 0, TQ3TextureParams.Make(True, False, False));
  Assert.AreEqual(1, FLog.Warnings.Count);
  Assert.IsTrue(Pos('gfx/none.tga', FLog.Warnings[0]) > 0, FLog.Warnings[0]);
  // the default image is made: five levels of 16 x 16 and smaller
  Assert.AreEqual(5, FApi.Count('TexImage2D'));
  // a name that is empty is a missing image too
  MakeStore(laNotFound).Define(2, '', 0, TQ3TextureParams.Make(True, False, False));
  Assert.AreEqual(2, FLog.Warnings.Count);
end;

procedure TTestQ3TextureStoreEdges.NonDovrebbeAvvisareSeLImmagineEQuellaDiDefault;
begin
  MakeStore(laNotFound).Define(1, '*default', 0, TQ3TextureParams.Make(True, False, False));
  Assert.AreEqual(0, FLog.Warnings.Count);
  Assert.AreEqual(5, FApi.Count('TexImage2D'));
end;

procedure TTestQ3TextureStoreEdges.DovrebbeUsareLImmagineDiDefaultSeIlCaricatoreSollevaUnEccezione;
begin
  MakeStore(laRaises).Define(1, 'gfx/damaged.tga', 0, TQ3TextureParams.Make(True, False, False));
  Assert.AreEqual(1, FLog.Warnings.Count);
  Assert.AreEqual(5, FApi.Count('TexImage2D'));
end;

procedure TTestQ3TextureStoreEdges.DovrebbeUsareLImmagineDiDefaultSeLImmagineNonSiPuoFare;
begin
  // the image loads but has fewer bytes than its size: the frame is not dropped, the default image is made
  MakeStore(laBadPixels).Define(1, 'gfx/short.tga', 0, TQ3TextureParams.Make(True, False, False));
  Assert.AreEqual(1, FLog.Warnings.Count, FLog.Warnings.Text);
  Assert.AreEqual(5, FApi.Count('TexImage2D'));
  Assert.IsTrue(FApi.Lines.IndexOf('TexParameter 2802 2901') >= 0, 'repeat, as the default image');
end;

procedure TTestQ3TextureStoreEdges.DovrebbeUsareLImmagineDiDefaultSeLaLightmapManca;
var
  LStore: IQ3TextureStore;
begin
  LStore := MakeStore(laNotFound);
  LStore.Define(1, '$lightmap', 7, TQ3TextureParams.Make(True, True, False));
  Assert.AreEqual(1, FLog.Warnings.Count);
  Assert.AreEqual(5, FApi.Count('TexImage2D'));
  LStore.Define(2, '$lightmap', -1, TQ3TextureParams.Make(True, True, False));
  Assert.AreEqual(2, FLog.Warnings.Count);
end;

procedure TTestQ3TextureStoreEdges.DovrebbeUsareLImmagineDiDefaultSeNonCeUnMondo;
var
  LStore: IQ3TextureStore;
begin
  LStore := MakeStore(laNotFound);
  LStore.SetWorld(nil);
  LStore.Define(1, '$lightmap', 0, TQ3TextureParams.Make(True, True, False));
  Assert.AreEqual(1, FLog.Warnings.Count);
end;

procedure TTestQ3TextureStoreEdges.DovrebbeMettereIlBordoBiancoSoloSullaNebbia;
var
  LStore: IQ3TextureStore;
begin
  LStore := MakeStore(laNotFound);
  LStore.Define(1, '*dlight', 0, TQ3TextureParams.Make(False, False, True));
  Assert.AreEqual(0, FApi.Count('TexBorderColor'));
  LStore.Define(2, '*fog', 0, TQ3TextureParams.Make(False, False, True));
  Assert.AreEqual(1, FApi.Count('TexBorderColor'));
end;

end.
