{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the video library - the drawing of a full screen page   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Video.PageDrawer;

interface

uses
  System.SysUtils,
  System.Classes,
  DUnitX.TestFramework,
  DelphiDoom.Video.PageDrawer.Intf,
  DelphiDoom.Video.PageDrawer;

type
  /// <summary>A host that writes every call in a log: the sequence is what the old V_PageDrawer did</summary>
  TFakePageHost = class(TInterfacedObject, IVideoPageHost)
  public
    Log: TStringList;
    External: Boolean;
    PatchWidth: Integer;
    PatchHeight: Integer;
    GameWidth: Integer;
    GameHeight: Integer;
    constructor Create;
    destructor Destroy; override;
    function TryDrawExternalTexture(const AName: string): Boolean;
    function CachePatch(const AName: string; out AWidth, AHeight: Integer): Pointer;
    procedure ReleasePatch(const APatch: Pointer);
    function GetScreenWidth: Integer;
    function GetScreenHeight: Integer;
    procedure OpenTemporaryPage(const AWidth, AHeight: Integer);
    procedure DrawPatchOnTemporary(const APatch: Pointer);
    procedure ScaleTemporaryPage(const AWidth, AHeight, ANewWidth, ANewHeight: Integer);
    procedure CopyTemporaryPageToScreen;
    procedure CloseTemporaryPage;
    procedure CopyStandardPageToScreen;
    procedure StretchToScreen;
  end;

  [TestFixture]
  [Category('video')]
  TTestVideoPageDrawer = class(TObject)
  strict private
    FHostObject: TFakePageHost;
    FHost: IVideoPageHost;
    FDrawer: IVideoPageDrawer;
    function Calls: string;
  public
    [Setup]
    procedure Setup;
    [Test]
    procedure DovrebbeRifiutareUnHostNil;
    [Test]
    procedure DovrebbeUsareLaTexturEsternaESoloStirare;
    [Test]
    procedure DovrebbeDisegnareUnaPaginaNormaleEStirarla;
    [Test]
    procedure DovrebbeSaltareLoStiramentoDiUnaPatchDi426x200ComeDoom;
    [Test]
    procedure DovrebbeStirareSempreUnaPatchDi426x200ComeStrife;
    [Test]
    procedure DovrebbeUsareLoSchermoTemporaneoPerUnaPatchGrandeCheEntra;
    [Test]
    procedure DovrebbeRiduttoLaPatchGrandeCheNonEntraNelloSchermo;
    [Test]
    procedure DovrebbeTrattareUnaPatchAltaPiuDi200ComeGrande;
  end;

implementation

{ TFakePageHost }

constructor TFakePageHost.Create;
begin
  inherited Create;
  Log := TStringList.Create;
  PatchWidth := 320;
  PatchHeight := 200;
  GameWidth := 640;
  GameHeight := 400;
end;

destructor TFakePageHost.Destroy;
begin
  Log.Free;
  inherited Destroy;
end;

function TFakePageHost.TryDrawExternalTexture(const AName: string): Boolean;
begin
  Log.Add('external ' + AName);
  Result := External;
end;

function TFakePageHost.CachePatch(const AName: string; out AWidth, AHeight: Integer): Pointer;
begin
  Log.Add('cache ' + AName);
  AWidth := PatchWidth;
  AHeight := PatchHeight;
  Result := @Log;
end;

procedure TFakePageHost.ReleasePatch(const APatch: Pointer);
begin
  Log.Add('release');
end;

function TFakePageHost.GetScreenWidth: Integer;
begin
  Result := GameWidth;
end;

function TFakePageHost.GetScreenHeight: Integer;
begin
  Result := GameHeight;
end;

procedure TFakePageHost.OpenTemporaryPage(const AWidth, AHeight: Integer);
begin
  Log.Add(Format('open %dx%d', [AWidth, AHeight]));
end;

procedure TFakePageHost.DrawPatchOnTemporary(const APatch: Pointer);
begin
  Log.Add('draw');
end;

procedure TFakePageHost.ScaleTemporaryPage(const AWidth, AHeight, ANewWidth, ANewHeight: Integer);
begin
  Log.Add(Format('scale %dx%d->%dx%d', [AWidth, AHeight, ANewWidth, ANewHeight]));
end;

procedure TFakePageHost.CopyTemporaryPageToScreen;
begin
  Log.Add('copybig');
end;

procedure TFakePageHost.CloseTemporaryPage;
begin
  Log.Add('close');
end;

procedure TFakePageHost.CopyStandardPageToScreen;
begin
  Log.Add('copy');
end;

procedure TFakePageHost.StretchToScreen;
begin
  Log.Add('stretch');
end;

{ TTestVideoPageDrawer }

function TTestVideoPageDrawer.Calls: string;
begin
  Result := StringReplace(Trim(FHostObject.Log.Text), sLineBreak, ',', [rfReplaceAll]);
end;

procedure TTestVideoPageDrawer.Setup;
begin
  FHostObject := TFakePageHost.Create;
  FHost := FHostObject;
  FDrawer := TVideoPageDrawer.Create(FHost);
end;

procedure TTestVideoPageDrawer.DovrebbeRifiutareUnHostNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TVideoPageDrawer.Create(nil);
    end,
    EArgumentNilException);
end;

procedure TTestVideoPageDrawer.DovrebbeUsareLaTexturEsternaESoloStirare;
begin
  FHostObject.External := True;
  FDrawer.Draw('TITLEPIC', False);
  Assert.AreEqual('external TITLEPIC,stretch', Calls);
end;

procedure TTestVideoPageDrawer.DovrebbeDisegnareUnaPaginaNormaleEStirarla;
begin
  FDrawer.Draw('HELP1', False);
  Assert.AreEqual('external HELP1,cache HELP1,draw,copy,stretch,release', Calls);
end;

procedure TTestVideoPageDrawer.DovrebbeSaltareLoStiramentoDiUnaPatchDi426x200ComeDoom;
begin
  FHostObject.PatchWidth := 426;
  FHostObject.PatchHeight := 200;
  FHostObject.GameWidth := 800;
  FHostObject.GameHeight := 600;
  FDrawer.Draw('WIDE', False);
  Assert.AreEqual('external WIDE,cache WIDE,open 426x200,draw,copybig,close,release', Calls);
end;

procedure TTestVideoPageDrawer.DovrebbeStirareSempreUnaPatchDi426x200ComeStrife;
begin
  FHostObject.PatchWidth := 426;
  FHostObject.PatchHeight := 200;
  FHostObject.GameWidth := 800;
  FHostObject.GameHeight := 600;
  FDrawer.Draw('WIDE', True);
  Assert.AreEqual('external WIDE,cache WIDE,open 426x200,draw,copybig,close,stretch,release', Calls);
end;

procedure TTestVideoPageDrawer.DovrebbeUsareLoSchermoTemporaneoPerUnaPatchGrandeCheEntra;
begin
  FHostObject.PatchWidth := 640;
  FHostObject.PatchHeight := 400;
  FHostObject.GameWidth := 640;
  FHostObject.GameHeight := 400;
  FDrawer.Draw('BIG', False);
  Assert.AreEqual('external BIG,cache BIG,open 640x400,draw,copybig,close,stretch,release', Calls);
end;

procedure TTestVideoPageDrawer.DovrebbeRiduttoLaPatchGrandeCheNonEntraNelloSchermo;
begin
  FHostObject.PatchWidth := 1280;
  FHostObject.PatchHeight := 800;
  FHostObject.GameWidth := 640;
  FHostObject.GameHeight := 400;
  FDrawer.Draw('HUGE', False);
  Assert.AreEqual(
    'external HUGE,cache HUGE,open 1280x800,draw,scale 1280x800->640x400,copybig,close,stretch,release', Calls);
end;

procedure TTestVideoPageDrawer.DovrebbeTrattareUnaPatchAltaPiuDi200ComeGrande;
begin
  FHostObject.PatchWidth := 320;
  FHostObject.PatchHeight := 240;
  FDrawer.Draw('TALL', False);
  Assert.AreEqual('external TALL,cache TALL,open 320x240,draw,copybig,close,stretch,release', Calls);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestVideoPageDrawer);

end.
