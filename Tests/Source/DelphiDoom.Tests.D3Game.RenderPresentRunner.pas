{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the frame that presents the entities to the renderer   }
{                                                                              }
{  Written for the repository; licensed under the GNU General Public License,  }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.RenderPresentRunner;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>The order of the calls of TD3RenderPresentRunner, on fakes that write them</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameRenderPresentRunner = class
  public
    [Test]
    procedure DovrebbePresentareDopoIlFotogramma;
    [Test]
    procedure DovrebbeRestituireLeDefinizioniPrimaDiCaricare;
    [Test]
    procedure DovrebbeRestituireLeDefinizioniPrimaDiScaricare;
  end;

implementation

uses
  System.SysUtils, System.Classes, DelphiDoom.D3Host.Session.Intf, DelphiDoom.D3Game.FramePresenter.Intf,
  DelphiDoom.D3Game.RenderPresentRunner;

type
  ICallLog = interface
    ['{9D3A7E21-5B6C-4F08-A2E4-61C8B07F3D95}']
    function Text: string;
  end;

  TCallLog = class(TInterfacedObject, ID3GameRunner, ID3MapLoader, ID3FramePresenter, ICallLog)
  strict private
    FCalls: TStringList;
  public
    constructor Create;
    destructor Destroy; override;
    procedure RunFrame(const ATicNumber: Integer);
    procedure LoadMap(const AMapName: AnsiString);
    procedure UnloadMap;
    procedure PresentFrame;
    procedure FreeAll;
    function Text: string;
  end;

constructor TCallLog.Create;
begin
  inherited Create;
  FCalls := TStringList.Create;
end;

destructor TCallLog.Destroy;
begin
  FCalls.Free;
  inherited Destroy;
end;

procedure TCallLog.RunFrame(const ATicNumber: Integer);
begin
  FCalls.Add('frame ' + IntToStr(ATicNumber));
end;

procedure TCallLog.LoadMap(const AMapName: AnsiString);
begin
  FCalls.Add('load ' + string(AMapName));
end;

procedure TCallLog.UnloadMap;
begin
  FCalls.Add('unload');
end;

procedure TCallLog.PresentFrame;
begin
  FCalls.Add('present');
end;

procedure TCallLog.FreeAll;
begin
  FCalls.Add('free');
end;

function TCallLog.Text: string;
begin
  Result := string.Join(',', FCalls.ToStringArray);
end;

{ TTestD3GameRenderPresentRunner }

procedure TTestD3GameRenderPresentRunner.DovrebbePresentareDopoIlFotogramma;
var
  LLog: ICallLog;
  LRunner: ID3GameRunner;
begin
  LLog := TCallLog.Create;
  LRunner := TD3RenderPresentRunner.Create(LLog as ID3GameRunner, LLog as ID3MapLoader, LLog as ID3FramePresenter);
  LRunner.RunFrame(7);
  LRunner.RunFrame(8);
  Assert.AreEqual('frame 7,present,frame 8,present', LLog.Text);
end;

procedure TTestD3GameRenderPresentRunner.DovrebbeRestituireLeDefinizioniPrimaDiCaricare;
var
  LLog: ICallLog;
  LLoader: ID3MapLoader;
begin
  LLog := TCallLog.Create;
  LLoader := TD3RenderPresentRunner.Create(LLog as ID3GameRunner, LLog as ID3MapLoader, LLog as ID3FramePresenter);
  LLoader.LoadMap('game/mars_city1');
  Assert.AreEqual('free,load game/mars_city1', LLog.Text);
end;

procedure TTestD3GameRenderPresentRunner.DovrebbeRestituireLeDefinizioniPrimaDiScaricare;
var
  LLog: ICallLog;
  LLoader: ID3MapLoader;
begin
  LLog := TCallLog.Create;
  LLoader := TD3RenderPresentRunner.Create(LLog as ID3GameRunner, LLog as ID3MapLoader, LLog as ID3FramePresenter);
  LLoader.UnloadMap;
  Assert.AreEqual('free,unload', LLog.Text);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameRenderPresentRunner);

end.
