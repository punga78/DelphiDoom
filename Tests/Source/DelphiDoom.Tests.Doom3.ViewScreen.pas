{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 headless program - the screen of the view   }
{  of the player (TD3ViewScreen)                                               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.ViewScreen;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Render.GuiModel, DelphiDoom.Doom3.GuiMaterials, DelphiDoom.Doom3.ViewScreen;

type
  /// <summary>
  ///   The renderSystem of idPlayerView over a gui model: the colour and the picture go into the model, the pictures
  ///   are counted by material
  /// </summary>
  [TestFixture]
  [Category('Doom3')]
  TTestDoom3ViewScreen = class
  strict private
    FMaterials: TD3GuiMaterials;
    FMaterialsRef: IInterface;
    FModel: TD3GuiModel;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>A full screen picture is one quad of the model, with the colour of SetColor4</summary>
    [Test]
    procedure DovrebbeDisegnareUnQuadNelGuiModel;
    /// <summary>The pictures are counted by material</summary>
    [Test]
    procedure DovrebbeContareLeFigurePerMateriale;
    /// <summary>The model and the materials are required</summary>
    [Test]
    procedure DovrebbeRifiutareModelloEMaterialiNil;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Game.ViewScreen.Intf;

const
  SBfgVision: AnsiString = 'textures/decals/bfgvision';

procedure TTestDoom3ViewScreen.Setup;
begin
  FMaterials := TD3GuiMaterials.Create;
  FMaterialsRef := FMaterials;
  FModel := TD3GuiModel.Create(FMaterials.FindMaterial('_default'));
end;

procedure TTestDoom3ViewScreen.TearDown;
begin
  FModel.Free;
  FMaterialsRef := nil;
end;

procedure TTestDoom3ViewScreen.DovrebbeDisegnareUnQuadNelGuiModel;
var
  LScreen: ID3ViewScreen;
begin
  LScreen := TD3ViewScreen.Create(FModel, FMaterials);
  LScreen.SetColor4(1, 1, 1, 1);
  LScreen.DrawStretchPic(0, 0, 640, 480, 0, 0, 1, 1, SBfgVision);
  Assert.AreEqual(4, FModel.NumVerts, 'a quad');
  Assert.AreEqual(6, FModel.NumIndexes, 'two triangles');
end;

procedure TTestDoom3ViewScreen.DovrebbeContareLeFigurePerMateriale;
var
  LScreen: TD3ViewScreen;
  LScreenRef: ID3ViewScreen;
begin
  LScreen := TD3ViewScreen.Create(FModel, FMaterials);
  LScreenRef := LScreen;
  LScreenRef.DrawStretchPic(0, 0, 640, 480, 0, 0, 1, 1, SBfgVision);
  LScreenRef.DrawStretchPic(0, 0, 640, 480, 0, 0, 1, 1, SBfgVision);
  LScreenRef.DrawStretchPic(0, 0, 64, 48, 0, 0, 1, 1, 'textures/other');
  Assert.AreEqual(3, LScreen.Total);
  Assert.AreEqual(2, LScreen.Pictures(SBfgVision));
  Assert.AreEqual(1, LScreen.Pictures('textures/other'));
  Assert.AreEqual(0, LScreen.Pictures('textures/none'));
end;

procedure TTestDoom3ViewScreen.DovrebbeRifiutareModelloEMaterialiNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3ViewScreen.Create(nil, FMaterials).Free;
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3ViewScreen.Create(FModel, nil).Free;
    end, EArgumentNilException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestDoom3ViewScreen);

end.
