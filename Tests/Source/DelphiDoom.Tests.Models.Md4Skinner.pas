{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the 3D models library - the skinning of MD4 over a     }
{  model made by hand (the parity with the C is in the tests of Q3Render)      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Models.Md4Skinner;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Models.Md4.Intf, DelphiDoom.Models.Md4Skinner.Intf;

type
  [TestFixture]
  [Category('Models')]
  TTestMd4Skinner = class
  strict private
    FModel: IMd4Model;
    FSkinner: IMd4Skinner;
  public
    [Setup]
    procedure Setup;
    [Test]
    procedure DovrebbeSommareIPesiDelleOssaDelFotogramma;
    [Test]
    procedure DovrebbeInterpolareLeOssaDeiDueFotogrammi;
    [Test]
    procedure NonDovrebbeToccareIlQuartoValoreNeIVerticiPrecedenti;
    [Test]
    procedure DovrebbeRifiutareSuperficiFotogrammiEBufferSbagliati;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Models.Md4.Types, DelphiDoom.Models.Md4.Model, DelphiDoom.Models.Md4.Factory;

procedure TTestMd4Skinner.Setup;

  // one bone: the identity moved along x
  function Frame(AMove: Single): TMd4Frame;
  begin
    Result := Default(TMd4Frame);
    Result.Bones := TArray<Single>.Create(1, 0, 0, AMove, 0, 1, 0, 0, 0, 0, 1, 0);
  end;

var
  LLod: TMd4Lod;
begin
  SetLength(LLod.Surfaces, 1);
  SetLength(LLod.Surfaces[0].Vertexes, 1);
  LLod.Surfaces[0].Vertexes[0] := Default(TMd4Vertex);
  LLod.Surfaces[0].Vertexes[0].Normal[2] := 1;
  LLod.Surfaces[0].Vertexes[0].NumWeights := 2;
  SetLength(LLod.Surfaces[0].Weights, 2);
  LLod.Surfaces[0].Weights[0] := Default(TMd4Weight);
  LLod.Surfaces[0].Weights[0].BoneWeight := 0.25;
  LLod.Surfaces[0].Weights[0].Offset[0] := 4;
  LLod.Surfaces[0].Weights[1] := Default(TMd4Weight);
  LLod.Surfaces[0].Weights[1].BoneWeight := 0.75;
  LLod.Surfaces[0].Weights[1].Offset[1] := 8;
  FModel := TMd4Model.Create('hand', 1, TArray<TMd4Frame>.Create(Frame(0), Frame(16)), TArray<TMd4Lod>.Create(LLod));
  FSkinner := TMd4Factory.CreateSkinner;
end;

procedure TTestMd4Skinner.DovrebbeSommareIPesiDelleOssaDelFotogramma;
var
  LXyz, LNormal: array[0..3] of Single;
begin
  FSkinner.Skin(FModel, 0, 0, 1, 1, 0.5, LXyz, LNormal, 0);
  // the same frame: no lerp, whatever the back lerp says
  Assert.AreEqual(Single(17), LXyz[0]);
  Assert.AreEqual(Single(6), LXyz[1]);
  Assert.AreEqual(Single(0), LXyz[2]);
  Assert.AreEqual(Single(1), LNormal[2]);
end;

procedure TTestMd4Skinner.DovrebbeInterpolareLeOssaDeiDueFotogrammi;
var
  LXyz, LNormal: array[0..3] of Single;
begin
  FSkinner.Skin(FModel, 0, 0, 1, 0, 0.25, LXyz, LNormal, 0);
  // three quarters of frame 1 (16) and one quarter of frame 0: the bone moves by 12
  Assert.AreEqual(Single(13), LXyz[0]);
  Assert.AreEqual(Single(6), LXyz[1]);
end;

procedure TTestMd4Skinner.NonDovrebbeToccareIlQuartoValoreNeIVerticiPrecedenti;
var
  LXyz, LNormal: array[0..7] of Single;
  LIndex: Integer;
begin
  for LIndex := 0 to 7 do
  begin
    LXyz[LIndex] := -1;
    LNormal[LIndex] := -1;
  end;
  FSkinner.Skin(FModel, 0, 0, 0, 0, 0, LXyz, LNormal, 1);
  for LIndex := 0 to 3 do
    Assert.AreEqual(Single(-1), LXyz[LIndex]);
  Assert.AreEqual(Single(1), LXyz[4]);
  Assert.AreEqual(Single(-1), LXyz[7]);
  Assert.AreEqual(Single(-1), LNormal[7]);
end;

procedure TTestMd4Skinner.DovrebbeRifiutareSuperficiFotogrammiEBufferSbagliati;
var
  LXyz, LNormal: array[0..3] of Single;
begin
  Assert.WillRaise(
    procedure
    begin
      FSkinner.Skin(FModel, 0, 1, 0, 0, 0, LXyz, LNormal, 0);
    end, EArgumentOutOfRangeException);
  Assert.WillRaise(
    procedure
    begin
      FSkinner.Skin(FModel, 0, 0, 2, 0, 0, LXyz, LNormal, 0);
    end, EArgumentOutOfRangeException);
  Assert.WillRaise(
    procedure
    begin
      FSkinner.Skin(FModel, 0, 0, 0, 0, 0, LXyz, LNormal, 1);
    end, EArgumentOutOfRangeException);
  Assert.WillRaise(
    procedure
    begin
      FSkinner.Skin(nil, 0, 0, 0, 0, 0, LXyz, LNormal, 0);
    end, EArgumentNilException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestMd4Skinner);

end.
