{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the variable images of the stages }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.VariableStageImages;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Classes,
  DUnitX.TestFramework,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.CopyImage.Intf,
  DelphiDoom.D3Backend.Material.Intf,
  DelphiDoom.D3Backend.DynamicStageImages.Intf;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendVariableStageImages = class(TObject)
  strict private
    FScratch: ID3BackendImage;
    FDefault: ID3BackendImage;
    FBlack: ID3BackendImage;
    FCinematicImage: ID3BackendCopyImage;
    FStages: ID3BackendDynamicStageImages;
    FLines: TStringList;
    FMaterial: ID3BackendMaterial;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRichiedereLeImmagini;
    [Test]
    procedure DovrebbeDareLeImmaginiDiGlobalImages;
    [Test]
    procedure DovrebbeDareLImmagineDellaCattura;
    [Test]
    procedure DovrebbeDareLaCinematicaDelloStadio;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Cinematic.Types,
  DelphiDoom.D3Backend.Cinematic.Intf,
  DelphiDoom.D3Backend.Cinematics.Intf,
  DelphiDoom.D3Backend.DynamicStageImages,
  DelphiDoom.D3Backend.VariableStageImages.Intf,
  DelphiDoom.D3Backend.VariableStageImages,
  DelphiDoom.Tests.D3Backend.FakeCopyImage,
  DelphiDoom.Tests.D3Backend.FakeMaterial,
  DelphiDoom.Tests.D3Backend.FakeCinematics;

{ TTestD3BackendVariableStageImages }

procedure TTestD3BackendVariableStageImages.Setup;
var
  LMaterial: TTestD3BackendMaterial;
begin
  FScratch := TTestD3BackendCopyImage.Create('_scratch', 16, 16);
  FDefault := TTestD3BackendCopyImage.Create('_default', 16, 16);
  FBlack := TTestD3BackendCopyImage.Create('_black', 16, 16);
  FCinematicImage := TTestD3BackendCopyImage.Create('_cinematic', 16, 16);
  FStages := TD3DynamicStageImages.Create(FScratch, FScratch);
  FLines := TStringList.Create;
  LMaterial := TTestD3BackendMaterial.Create('textures/screen', True, TMaterialCoverage.Translucent, 2, 0, 0);
  FMaterial := LMaterial;
  LMaterial.AddStage(Default(TMaterialStage), nil);
end;

procedure TTestD3BackendVariableStageImages.TearDown;
begin
  FMaterial := nil;
  FLines.Free;
  FStages := nil;
  FCinematicImage := nil;
  FBlack := nil;
  FDefault := nil;
  FScratch := nil;
end;

procedure TTestD3BackendVariableStageImages.DovrebbeRichiedereLeImmagini;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3VariableStageImages.Create(nil, nil, FDefault, FBlack, FCinematicImage);
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3VariableStageImages.Create(FStages, nil, nil, FBlack, FCinematicImage);
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3VariableStageImages.Create(FStages, nil, FDefault, nil, FCinematicImage);
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3VariableStageImages.Create(FStages, nil, FDefault, FBlack, nil);
    end, EArgumentNilException);
end;

procedure TTestD3BackendVariableStageImages.DovrebbeDareLeImmaginiDiGlobalImages;
var
  LImages: ID3BackendVariableStageImages;
begin
  LImages := TD3VariableStageImages.Create(FStages, nil, FDefault, FBlack, FCinematicImage);
  Assert.AreEqual('_default', string(LImages.DefaultImage.Name));
  Assert.AreEqual('_black', string(LImages.BlackImage.Name));
  Assert.AreEqual('_cinematic', string(LImages.CinematicImage.Name));
end;

procedure TTestD3BackendVariableStageImages.DovrebbeDareLImmagineDellaCattura;
var
  LImages: ID3BackendVariableStageImages;
begin
  LImages := TD3VariableStageImages.Create(FStages, nil, FDefault, FBlack, FCinematicImage);
  Assert.IsNull(LImages.DynamicStageImage(FMaterial, 0));
  FStages.CaptureImage(FMaterial, 0, TMaterialDynamicImage.MirrorRender);
  Assert.AreEqual('_scratch', string(LImages.DynamicStageImage(FMaterial, 0).Name));
end;

procedure TTestD3BackendVariableStageImages.DovrebbeDareLaCinematicaDelloStadio;
var
  LCinematics: TTestD3BackendCinematics;
  LCinematicsReference: ID3BackendCinematics;
  LImages: ID3BackendVariableStageImages;
  LFrame: TD3BackendCinematicFrame;
begin
  // without cinematics no stage has one
  LImages := TD3VariableStageImages.Create(FStages, nil, FDefault, FBlack, FCinematicImage);
  Assert.IsNull(LImages.Cinematic(FMaterial, 0));
  LCinematics := TTestD3BackendCinematics.Create(FLines);
  LCinematicsReference := LCinematics;
  LCinematics.Add('textures/screen', 0, 2, 3, 7);
  LImages := TD3VariableStageImages.Create(FStages, LCinematicsReference, FDefault, FBlack, FCinematicImage);
  Assert.IsNull(LImages.Cinematic(FMaterial, 1));
  LFrame := LImages.Cinematic(FMaterial, 0).ImageForTime(1750);
  Assert.AreEqual(2, LFrame.Width);
  Assert.AreEqual(3, LFrame.Height);
  Assert.AreEqual(24, Integer(Length(LFrame.Pixels)));
  Assert.AreEqual('CINEMATIC 1750', FLines[0]);
end;

end.
