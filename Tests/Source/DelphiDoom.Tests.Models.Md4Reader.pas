{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the 3D models library - the reader of MD4 files, over  }
{  the files of Tools\Verifica\254\Make-Q3Md4.ps1 and damaged copies of them   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Models.Md4Reader;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.Models.Md4.Intf, DelphiDoom.Models.Md4Reader.Intf;

type
  [TestFixture]
  [Category('Models')]
  TTestMd4Reader = class
  strict private
    FReader: IMd4Reader;
    FData: TBytes;
    procedure AssertRefused(const AData: TBytes; const AMessage: string);
    function Patched(AOffset, AValue: Integer): TBytes;
  public
    [Setup]
    procedure Setup;
    [Test]
    procedure DovrebbeLeggereFotogrammiOssaLivelliESuperfici;
    [Test]
    [TestCase('versione', '4,2')]
    [TestCase('nessun fotogramma', '72,0')]
    [TestCase('troppe ossa', '76,129')]
    [TestCase('nessun livello', '88,0')]
    [TestCase('fotogrammi fuori dal file', '84,2000000')]
    [TestCase('livelli fuori dal file', '92,-8')]
    procedure DovrebbeRifiutareUnaTestataSbagliata(AOffset, AValue: Integer);
    [Test]
    procedure DovrebbeRifiutareUnOssoCheNonCe;
    [Test]
    procedure DovrebbeRifiutareUnFileTroncato;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Models.Md4.Types, DelphiDoom.Models.Md4.Factory, DelphiDoom.Tests.Shared.Files;

procedure TTestMd4Reader.Setup;
begin
  FReader := TMd4Factory.CreateReader;
  FData := TFile.ReadAllBytes(TTestFiles.DataFile('Q3Render', 'md4' + PathDelim + 'small.md4'));
end;

function TTestMd4Reader.Patched(AOffset, AValue: Integer): TBytes;
begin
  Result := Copy(FData);
  Move(AValue, Result[AOffset], SizeOf(AValue));
end;

procedure TTestMd4Reader.AssertRefused(const AData: TBytes; const AMessage: string);
begin
  Assert.WillRaise(
    procedure
    begin
      FReader.Read(AData, 'bad');
    end, EMd4Exception, AMessage);
end;

procedure TTestMd4Reader.DovrebbeLeggereFotogrammiOssaLivelliESuperfici;
var
  LModel: IMd4Model;
  LSurface: TMd4Surface;
begin
  LModel := FReader.Read(FData, 'small');
  Assert.AreEqual('small', LModel.Name);
  Assert.AreEqual(4, LModel.NumFrames);
  Assert.AreEqual(3, LModel.NumBones);
  Assert.AreEqual(2, LModel.NumLods);
  Assert.AreEqual<Integer>(3 * MD4_BONE_FLOATS, Length(LModel.Frames[3].Bones));
  Assert.AreEqual(Single(13), LModel.Frames[3].Radius);
  LSurface := LModel.Lods[0].Surfaces[0];
  // the surface names are lowercased, the shaders are not touched
  Assert.AreEqual('torso_a', string(LSurface.Name));
  Assert.AreEqual('models/md4/torso', string(LSurface.Shader));
  Assert.AreEqual<Integer>(7, Length(LSurface.Vertexes));
  Assert.AreEqual<Integer>(12, Length(LSurface.Triangles));
  Assert.AreEqual<Integer>(LSurface.Vertexes[6].FirstWeight + LSurface.Vertexes[6].NumWeights,
    Length(LSurface.Weights));
end;

procedure TTestMd4Reader.DovrebbeRifiutareUnaTestataSbagliata(AOffset, AValue: Integer);
begin
  AssertRefused(Patched(AOffset, AValue), Format('offset %d value %d', [AOffset, AValue]));
end;

procedure TTestMd4Reader.DovrebbeRifiutareUnOssoCheNonCe;
begin
  // one bone only: the weights of the file name the bones 0 to 2
  AssertRefused(Patched(76, 1), 'bone of a weight');
end;

procedure TTestMd4Reader.DovrebbeRifiutareUnFileTroncato;
begin
  AssertRefused(Copy(FData, 0, Length(FData) - 40), 'truncated');
  AssertRefused(Copy(FData, 0, 60), 'header');
  AssertRefused(nil, 'empty');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestMd4Reader);

end.
