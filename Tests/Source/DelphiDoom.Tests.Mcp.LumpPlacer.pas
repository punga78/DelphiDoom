{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - posto dei lump e nomi                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.LumpPlacer;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DelphiDoom.Wad.Intf;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpLumpPlacer = class
  strict private
    FBuilder: IWadBuilder;
    function Names: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeSostituireLUltimoLumpConQuelNome;
    [Test]
    procedure DovrebbeAggiungereInFondoUnLumpNuovo;
    [Test]
    procedure DovrebbeAggiungereIMarcatoriDegliSprite;
    [Test]
    procedure DovrebbeInserirePrimaDellaFineDelloSpazio;
    [Test]
    procedure DovrebbeSostituireNelloSpazio;
    [Test]
    procedure DovrebbeUsareLUltimoSpazioDeiFlat;
  end;

implementation

uses
  DelphiDoom.Wad.Types,
  DelphiDoom.Wad.Factory,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Resource.Types,
  DelphiDoom.Mcp.LumpPlacer;

{ TTestMcpLumpPlacer }

procedure TTestMcpLumpPlacer.Setup;
begin
  FBuilder := TWadFactory.CreateBuilder(TWadKind.PWad);
end;

procedure TTestMcpLumpPlacer.TearDown;
begin
  FBuilder := nil;
end;

function TTestMcpLumpPlacer.Names: string;
var
  LIndex: Integer;
begin
  Result := '';
  for LIndex := 0 to FBuilder.Count - 1 do
    Result := Result + FBuilder.LumpNames[LIndex] + ' ';
  Result := Trim(Result);
end;

procedure TTestMcpLumpPlacer.DovrebbeSostituireLUltimoLumpConQuelNome;
var
  LPlacement: TMcpLumpPlacement;
begin
  FBuilder.AddLump('DSPISTOL', TBytes.Create(1));
  FBuilder.AddLump('OTHER', nil);
  FBuilder.AddLump('DSPISTOL', TBytes.Create(2));
  LPlacement := TMcpLumpPlacer.Put(FBuilder, 'DSPISTOL', TBytes.Create(9, 9), TMcpLumpNamespace.None);
  Assert.AreEqual(2, LPlacement.Index);
  Assert.AreEqual('replaced', LPlacement.Action);
  Assert.AreEqual(2, Integer(Length(FBuilder.LumpData[2])));
  Assert.AreEqual(1, Integer(Length(FBuilder.LumpData[0])));
end;

procedure TTestMcpLumpPlacer.DovrebbeAggiungereInFondoUnLumpNuovo;
var
  LPlacement: TMcpLumpPlacement;
begin
  FBuilder.AddLump('OTHER', nil);
  LPlacement := TMcpLumpPlacer.Put(FBuilder, 'D_RUNNIN', TBytes.Create(1), TMcpLumpNamespace.None);
  Assert.AreEqual(1, LPlacement.Index);
  Assert.AreEqual('added', LPlacement.Action);
  Assert.IsFalse(LPlacement.MarkersAdded);
end;

procedure TTestMcpLumpPlacer.DovrebbeAggiungereIMarcatoriDegliSprite;
var
  LPlacement: TMcpLumpPlacement;
begin
  FBuilder.AddLump('OTHER', nil);
  LPlacement := TMcpLumpPlacer.Put(FBuilder, 'TROOA1', TBytes.Create(1), TMcpLumpNamespace.Sprites);
  Assert.AreEqual('OTHER SS_START TROOA1 SS_END', Names);
  Assert.AreEqual(2, LPlacement.Index);
  Assert.IsTrue(LPlacement.MarkersAdded);
end;

procedure TTestMcpLumpPlacer.DovrebbeInserirePrimaDellaFineDelloSpazio;
var
  LPlacement: TMcpLumpPlacement;
begin
  FBuilder.AddLump('S_START', nil);
  FBuilder.AddLump('POSSA1', TBytes.Create(1));
  FBuilder.AddLump('S_END', nil);
  FBuilder.AddLump('TROOA1', TBytes.Create(1));
  LPlacement := TMcpLumpPlacer.Put(FBuilder, 'TROOA1', TBytes.Create(2), TMcpLumpNamespace.Sprites);
  // the lump with the same name outside the markers is not the sprite
  Assert.AreEqual('S_START POSSA1 TROOA1 S_END TROOA1', Names);
  Assert.AreEqual(2, LPlacement.Index);
  Assert.AreEqual('inserted', LPlacement.Action);
end;

procedure TTestMcpLumpPlacer.DovrebbeSostituireNelloSpazio;
var
  LPlacement: TMcpLumpPlacement;
begin
  FBuilder.AddLump('SS_START', nil);
  FBuilder.AddLump('TROOA1', TBytes.Create(1));
  FBuilder.AddLump('SS_END', nil);
  LPlacement := TMcpLumpPlacer.Put(FBuilder, 'TROOA1', TBytes.Create(2, 2), TMcpLumpNamespace.Sprites);
  Assert.AreEqual('SS_START TROOA1 SS_END', Names);
  Assert.AreEqual('replaced', LPlacement.Action);
  Assert.AreEqual(2, Integer(Length(FBuilder.LumpData[1])));
end;

procedure TTestMcpLumpPlacer.DovrebbeUsareLUltimoSpazioDeiFlat;
begin
  FBuilder.AddLump('F_START', nil);
  FBuilder.AddLump('F_END', nil);
  FBuilder.AddLump('FF_START', nil);
  FBuilder.AddLump('FF_END', nil);
  TMcpLumpPlacer.Put(FBuilder, 'GRASS1', TBytes.Create(1), TMcpLumpNamespace.Flats);
  Assert.AreEqual('F_START F_END FF_START GRASS1 FF_END', Names);
end;

end.
