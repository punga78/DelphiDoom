{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the video library - the filling of a screen with tiles  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Video.TileScreen;

interface

uses
  System.SysUtils,
  System.Classes,
  DUnitX.TestFramework,
  DelphiDoom.Video.TileGrid,
  DelphiDoom.Video.PageDrawer.Intf,
  DelphiDoom.Video.TileScreen;

type
  /// <summary>A host that writes every call in a log: the sequence is what the old V_TileScreen8 did</summary>
  TFakeTileHost = class(TInterfacedObject, IVideoTileHost)
  public
    Log: TStringList;
    LumpNumber: Integer;
    Length: Integer;
    IsFlat: Boolean;
    IsPatch: Boolean;
    PatchWidth: Integer;
    PatchHeight: Integer;
    LeftOffset: Integer;
    TopOffset: Integer;
    constructor Create;
    destructor Destroy; override;
    function CheckLump(const AName: string): Integer;
    function LumpLength(const ALump: Integer): Integer;
    function ShrinkFlat(const AName: string; const ASize: Integer; const ADest: PByte): Boolean;
    procedure FillScreenWithFlat(const AFlat: PByte; const AScreen: Integer);
    function DescribePatch(const ALump, ASize: Integer; out AWidth, AHeight, ALeftOffset, ATopOffset: Integer): Boolean;
    procedure FillScreenWithPatch(const AName: string; const APositions: TArray<TVideoTilePosition>;
      const AScreen: Integer);
  end;

  [TestFixture]
  [Category('video')]
  TTestVideoTileScreen = class(TObject)
  strict private
    FHostObject: TFakeTileHost;
    FHost: IVideoTileHost;
    FTiles: IVideoTileScreen;
    function Calls: string;
  public
    [Setup]
    procedure Setup;
    [Test]
    procedure DovrebbeRifiutareUnHostNil;
    [Test]
    procedure DovrebbeDareFalsoSeIlLumpNonEsiste;
    [Test]
    procedure DovrebbeRipetereUnFlat;
    [Test]
    procedure DovrebbeDisegnareUnaPatchNeiPostiDellaGriglia;
    [Test]
    procedure DovrebbeDareFalsoPerUnaPatchNonValida;
    [Test]
    procedure DovrebbeDareFalsoPerUnaPatchSenzaDimensione;
  end;

implementation

{ TFakeTileHost }

constructor TFakeTileHost.Create;
begin
  inherited Create;
  Log := TStringList.Create;
  LumpNumber := 5;
  Length := 4096;
end;

destructor TFakeTileHost.Destroy;
begin
  Log.Free;
  inherited Destroy;
end;

function TFakeTileHost.CheckLump(const AName: string): Integer;
begin
  Log.Add('check ' + AName);
  Result := LumpNumber;
end;

function TFakeTileHost.LumpLength(const ALump: Integer): Integer;
begin
  Log.Add('length ' + IntToStr(ALump));
  Result := Length;
end;

function TFakeTileHost.ShrinkFlat(const AName: string; const ASize: Integer; const ADest: PByte): Boolean;
begin
  Log.Add(Format('shrink %s %d', [AName, ASize]));
  Result := IsFlat;
end;

procedure TFakeTileHost.FillScreenWithFlat(const AFlat: PByte; const AScreen: Integer);
begin
  Log.Add('flat ' + IntToStr(AScreen));
end;

function TFakeTileHost.DescribePatch(const ALump, ASize: Integer;
  out AWidth, AHeight, ALeftOffset, ATopOffset: Integer): Boolean;
begin
  Log.Add('describe ' + IntToStr(ALump));
  AWidth := PatchWidth;
  AHeight := PatchHeight;
  ALeftOffset := LeftOffset;
  ATopOffset := TopOffset;
  Result := IsPatch;
end;

procedure TFakeTileHost.FillScreenWithPatch(const AName: string;
  const APositions: TArray<TVideoTilePosition>; const AScreen: Integer);
begin
  Log.Add(Format('patch %s x%d on %d', [AName, System.Length(APositions), AScreen]));
end;

{ TTestVideoTileScreen }

function TTestVideoTileScreen.Calls: string;
begin
  Result := StringReplace(Trim(FHostObject.Log.Text), sLineBreak, ',', [rfReplaceAll]);
end;

procedure TTestVideoTileScreen.Setup;
begin
  FHostObject := TFakeTileHost.Create;
  FHost := FHostObject;
  FTiles := TVideoTileScreen.Create(FHost);
end;

procedure TTestVideoTileScreen.DovrebbeRifiutareUnHostNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TVideoTileScreen.Create(nil);
    end,
    EArgumentNilException);
end;

procedure TTestVideoTileScreen.DovrebbeDareFalsoSeIlLumpNonEsiste;
begin
  FHostObject.LumpNumber := -1;
  Assert.IsFalse(FTiles.Fill('NOPE', 3));
  Assert.AreEqual('check NOPE', Calls);
end;

procedure TTestVideoTileScreen.DovrebbeRipetereUnFlat;
begin
  FHostObject.IsFlat := True;
  Assert.IsTrue(FTiles.Fill('FLOOR4_8', 3));
  Assert.AreEqual('check FLOOR4_8,length 5,shrink FLOOR4_8 4096,flat 3', Calls);
end;

procedure TTestVideoTileScreen.DovrebbeDisegnareUnaPatchNeiPostiDellaGriglia;
begin
  FHostObject.IsPatch := True;
  FHostObject.PatchWidth := 100;
  FHostObject.PatchHeight := 100;
  // no offsets: x at 0,100,200,300 and y at 0,100 (the old loops)
  Assert.IsTrue(FTiles.Fill('PATCH', 4));
  Assert.AreEqual('check PATCH,length 5,shrink PATCH 4096,describe 5,patch PATCH x8 on 4', Calls);
end;

procedure TTestVideoTileScreen.DovrebbeDareFalsoPerUnaPatchNonValida;
begin
  Assert.IsFalse(FTiles.Fill('JUNK', 4));
  Assert.AreEqual('check JUNK,length 5,shrink JUNK 4096,describe 5', Calls);
end;

procedure TTestVideoTileScreen.DovrebbeDareFalsoPerUnaPatchSenzaDimensione;
begin
  FHostObject.IsPatch := True;
  FHostObject.PatchWidth := 0;
  FHostObject.PatchHeight := 10;
  Assert.IsFalse(FTiles.Fill('EMPTY', 4));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestVideoTileScreen);

end.
