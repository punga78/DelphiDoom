{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the renderer library - a new record of a flat          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Renderer.FlatRecord;

{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework,
  DelphiDoom.Renderer.FlatRecord;

type
  [TestFixture]
  [Category('renderer')]
  TTestRendererFlatRecord = class(TObject)
  private
    const
      // what a memory that is not zeroed may hold
      GARBAGE = $A5;
    type
      /// <summary>Stands for flat_t of the software renderer: it has the external texture</summary>
      TFakeSoftwareFlat = packed record
        Name: array[0..7] of AnsiChar;
        Width: SmallInt;
        Height: SmallInt;
        Flat32: Pointer;
        TerrainType: Integer;
        Translation: Integer;
        Lump: Integer;
        Size: Integer;
      end;
      /// <summary>Stands for a flat record without the external texture (flat_t of the OpenGL
      ///   renderer before issue #252 declared flat32 in both renderers)</summary>
      TFakeGlFlat = packed record
        Name: array[0..7] of AnsiChar;
        Width: SmallInt;
        Height: SmallInt;
        TerrainType: Integer;
        Translation: Integer;
        Lump: Integer;
        Size: Integer;
      end;
  public
    [Test]
    procedure DovrebbeAzzerareDimensioniESizeDelFlatSoftware;
    [Test]
    procedure DovrebbeAzzerareDimensioniESizeDelFlatOpenGl;
    [Test]
    procedure DovrebbeNonScrivereOltreIlRecord;
  end;

implementation

{ TTestRendererFlatRecord }

procedure TTestRendererFlatRecord.DovrebbeAzzerareDimensioniESizeDelFlatSoftware;
var
  LFlat: TFakeSoftwareFlat;
begin
  FillChar(LFlat, SizeOf(LFlat), GARBAGE);

  TRendererFlatRecord.Clear(@LFlat, SizeOf(LFlat));

  Assert.AreEqual(0, LFlat.Size, 'size');
  Assert.AreEqual(0, Integer(LFlat.Width), 'width');
  Assert.AreEqual(0, Integer(LFlat.Height), 'height');
  Assert.IsFalse(Assigned(LFlat.Flat32), 'flat32');
end;

procedure TTestRendererFlatRecord.DovrebbeAzzerareDimensioniESizeDelFlatOpenGl;
var
  LFlat: TFakeGlFlat;
begin
  FillChar(LFlat, SizeOf(LFlat), GARBAGE);

  TRendererFlatRecord.Clear(@LFlat, SizeOf(LFlat));

  Assert.AreEqual(0, LFlat.Size, 'size');
  Assert.AreEqual(0, Integer(LFlat.Width), 'width');
  Assert.AreEqual(0, Integer(LFlat.Height), 'height');
end;

procedure TTestRendererFlatRecord.DovrebbeNonScrivereOltreIlRecord;
var
  LBytes: array[0..SizeOf(TFakeSoftwareFlat)] of Byte;
  LIndex: Integer;
begin
  FillChar(LBytes, SizeOf(LBytes), GARBAGE);

  TRendererFlatRecord.Clear(@LBytes[0], SizeOf(TFakeSoftwareFlat));

  for LIndex := 0 to SizeOf(TFakeSoftwareFlat) - 1 do
    Assert.AreEqual(0, Integer(LBytes[LIndex]));
  Assert.AreEqual(Integer(GARBAGE), Integer(LBytes[SizeOf(TFakeSoftwareFlat)]));
end;

end.
