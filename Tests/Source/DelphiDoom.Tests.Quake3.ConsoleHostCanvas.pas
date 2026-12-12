{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the console on a renderer      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.ConsoleHostCanvas;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.Q3Render.Intf, DelphiDoom.Q3Host.ClientRecordingRenderer,
  DelphiDoom.Q3Host.Client.Intf, DelphiDoom.Quake3.Console.Intf;

type
  /// <summary>Keeps the last 2D color it was given</summary>
  TQ3FakeRender2DColor = class(TInterfacedObject, IQ3Render2DColor)
  public
    /// <summary>The color of the last call</summary>
    Color: TArray<Single>;
    /// <inheritdoc/>
    procedure SetPicColor(const AColor: TArray<Single>);
  end;

  [TestFixture]
  [Category('Quake3')]
  // stile-ok: S05 finto usato solo da questa fixture
  TTestQ3ConsoleHostCanvas = class
  strict private
    FRenderer: TQ3RecordingRenderer;
    FColor: TQ3FakeRender2DColor;
    FCanvas: IQ3ConsoleCanvas;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure ShaderEImmaginiDovrebberoAndareAlRenderer;
    [Test]
    procedure IlColoreNonDovrebbePassareDalRendererDelModulo;
  end;

implementation

uses
  DelphiDoom.Quake3.Console.HostCanvas;

procedure TQ3FakeRender2DColor.SetPicColor(const AColor: TArray<Single>);
begin
  Color := AColor;
end;

procedure TTestQ3ConsoleHostCanvas.Setup;
var
  LRenderer: IQ3HostRenderer;
  LColor: IQ3Render2DColor;
begin
  FRenderer := TQ3RecordingRenderer.Create;
  LRenderer := FRenderer;
  FColor := TQ3FakeRender2DColor.Create;
  LColor := FColor;
  FCanvas := TQ3ConsoleHostCanvas.Create(LRenderer, LColor);
end;

procedure TTestQ3ConsoleHostCanvas.TearDown;
begin
  // the canvas holds the renderer and the color
  FCanvas := nil;
end;

procedure TTestQ3ConsoleHostCanvas.ShaderEImmaginiDovrebberoAndareAlRenderer;
var
  LShader: Integer;
begin
  LShader := FCanvas.RegisterShader('white');
  Assert.AreEqual(LShader, FCanvas.RegisterShader('white'), 'lo stesso nome, lo stesso handle');
  FCanvas.DrawStretchPic(0, 0, 8, 16, 0, 0, 1, 1, LShader);
  Assert.AreEqual<Integer>(2, FRenderer.CallCount('RegisterShader'));
  Assert.AreEqual<Integer>(1, FRenderer.CallCount('DrawStretchPic'));
end;

procedure TTestQ3ConsoleHostCanvas.IlColoreNonDovrebbePassareDalRendererDelModulo;
begin
  FCanvas.SetColor(1, 0, 0, 1);
  Assert.AreEqual<Integer>(4, Length(FColor.Color));
  Assert.AreEqual(1.0, FColor.Color[0], 0.0);
  Assert.AreEqual(0.0, FColor.Color[1], 0.0);
  Assert.AreEqual<Integer>(0, FRenderer.CallCount('SetColor'));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3ConsoleHostCanvas);

end.
