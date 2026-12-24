{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 map viewer - the files of the models        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.View.ModelLibrary;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Doom3.View.ModelLibrary,
  DelphiDoom.Tests.Wad.MemoryDisk;

type
  /// <summary>The model files of a made up game</summary>
  [TestFixture]
  [Category('Doom3View')]
  TTestD3ViewModelLibrary = class
  strict private
    FDisk: TMemoryGameDisk;
    FDiskReference: IGameDisk;
    FFileSystem: IGameFileSystem;
    FLibrary: TD3ViewModelLibrary;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeSollevareEccezioneSeIlFileSystemENil;
    [Test]
    procedure DovrebbeNonTrovareUnFileMancante;
    [Test]
    procedure DovrebbeNonLeggereUnFormatoSconosciuto;
    [Test]
    procedure DovrebbeLeggereUnModelloAseUnaSolaVolta;
  end;

implementation

uses
  DelphiDoom.Doom3.View.Model, DelphiDoom.Tests.Doom3.View.Data, DelphiDoom.Tests.Models.StaticBuilders;

procedure TTestD3ViewModelLibrary.Setup;
begin
  FDisk := TD3ViewTestData.CreateDisk;
  FDiskReference := FDisk;
  FDisk.AddFile(TD3ViewTestData.GAME_FOLDER + 'models\cube.ase', StaticDataFile('cube.ase'));
  FDisk.AddText(TD3ViewTestData.GAME_FOLDER + 'models\cube.xyz', 'not a model');
  FFileSystem := TD3ViewTestData.CreateFileSystem(FDiskReference);
  FLibrary := TD3ViewModelLibrary.Create(FFileSystem);
end;

procedure TTestD3ViewModelLibrary.TearDown;
begin
  FreeAndNil(FLibrary);
  FFileSystem := nil;
  FDiskReference := nil;
end;

procedure TTestD3ViewModelLibrary.DovrebbeSollevareEccezioneSeIlFileSystemENil;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3ViewModelLibrary.Create(nil).Free;
    end, EArgumentNilException);
end;

procedure TTestD3ViewModelLibrary.DovrebbeNonTrovareUnFileMancante;
begin
  Assert.IsNull(FLibrary.Find('models/none.ase'));
  Assert.IsNull(FLibrary.Find('models/none.ase'));
end;

procedure TTestD3ViewModelLibrary.DovrebbeNonLeggereUnFormatoSconosciuto;
begin
  Assert.IsNull(FLibrary.Find('models/cube.xyz'));
end;

procedure TTestD3ViewModelLibrary.DovrebbeLeggereUnModelloAseUnaSolaVolta;
var
  LModel: TD3ViewModel;
  LIndex: Integer;
  LVertexes: Integer;
begin
  LModel := FLibrary.Find('MODELS\Cube.ase');
  Assert.IsNotNull(LModel);
  LVertexes := 0;
  for LIndex := 0 to LModel.Surfaces.Count - 1 do
    Inc(LVertexes, Length(LModel.Surfaces[LIndex].Vertices));
  Assert.AreEqual(8, LVertexes);
  Assert.IsTrue(LModel = FLibrary.Find('models/cube.ase'), 'stesso modello');
end;

end.
