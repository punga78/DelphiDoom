{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - palette degli strumenti delle immagini    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.PaletteColors;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpPaletteColors = class
  public
    [Test]
    procedure DovrebbeDareLaPaletteDiDoomSenzaBadareAlleMaiuscole;
    [Test]
    procedure DovrebbeDarePaletteDiverseAiQuattroGiochi;
    [Test]
    procedure DovrebbeRifiutareUnGiocoSenzaPalette;
    [Test]
    procedure DovrebbeLeggereIlPrimoBloccoDelPlaypal;
    [Test]
    procedure DovrebbeRifiutareUnPlaypalCorto;
    [Test]
    procedure DovrebbeMettereIlRossoNelByteBasso;
  end;

implementation

uses
  DelphiDoom.Palette.GamePalettes,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.PaletteColors;

{ TTestMcpPaletteColors }

procedure TTestMcpPaletteColors.DovrebbeDareLaPaletteDiDoomSenzaBadareAlleMaiuscole;
begin
  Assert.AreEqual(768, Integer(Length(TMcpPaletteColors.FromGame('DOOM'))));
  Assert.IsTrue(CompareMem(@TGamePalettes.Colors(gpDoom)[0], @TMcpPaletteColors.FromGame('Doom')[0], 768));
end;

procedure TTestMcpPaletteColors.DovrebbeDarePaletteDiverseAiQuattroGiochi;
var
  LGame: string;
  LOther: string;
begin
  Assert.AreEqual(4, Integer(Length(TMcpPaletteColors.GameNames)));
  for LGame in TMcpPaletteColors.GameNames do
    for LOther in TMcpPaletteColors.GameNames do
      if LGame <> LOther then
        Assert.IsFalse(CompareMem(@TMcpPaletteColors.FromGame(LGame)[0], @TMcpPaletteColors.FromGame(LOther)[0],
          768), LGame + ' ' + LOther);
end;

procedure TTestMcpPaletteColors.DovrebbeRifiutareUnGiocoSenzaPalette;
begin
  Assert.WillRaise(
    procedure
    begin
      TMcpPaletteColors.FromGame('quake');
    end, EMcpToolException);
end;

procedure TTestMcpPaletteColors.DovrebbeLeggereIlPrimoBloccoDelPlaypal;
var
  LPlaypal: TBytes;
  LPalette: TBytes;
begin
  SetLength(LPlaypal, 2 * 768);
  FillChar(LPlaypal[0], Length(LPlaypal), 7);
  LPlaypal[767] := 9;
  LPlaypal[768] := 1;
  LPalette := TMcpPaletteColors.FromPlaypal(LPlaypal);
  Assert.AreEqual(768, Integer(Length(LPalette)));
  Assert.AreEqual(9, Integer(LPalette[767]));
end;

procedure TTestMcpPaletteColors.DovrebbeRifiutareUnPlaypalCorto;
begin
  Assert.WillRaise(
    procedure
    var
      LShort: TBytes;
    begin
      SetLength(LShort, 767);
      TMcpPaletteColors.FromPlaypal(LShort);
    end, EMcpToolException);
end;

procedure TTestMcpPaletteColors.DovrebbeMettereIlRossoNelByteBasso;
var
  LPalette: TBytes;
begin
  SetLength(LPalette, 768);
  FillChar(LPalette[0], 768, 0);
  LPalette[3] := $11;
  LPalette[4] := $22;
  LPalette[5] := $33;
  Assert.AreEqual(Cardinal($00332211), TMcpPaletteColors.ToPixels(LPalette)[1]);
end;

end.
