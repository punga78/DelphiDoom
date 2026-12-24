{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 headless program - a material of a gui without renderer
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.GuiMaterial;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Doom3')]
  TTestD3GuiMaterial = class
  public
    [Test]
    procedure DovrebbeAvereSoloIlNome;
    [Test]
    procedure DovrebbeRestareSenzaImmagineNeFilmatoDopoGliAggiornamenti;
  end;

implementation

uses
  DelphiDoom.Doom3.GuiMaterial, DelphiDoom.Gui.Material.Intf;

procedure TTestD3GuiMaterial.DovrebbeAvereSoloIlNome;
var
  LMaterial: IGuiMaterial;
begin
  LMaterial := TD3GuiMaterial.Create('guis/assets/x');
  Assert.AreEqual('guis/assets/x', string(LMaterial.GetName));
  Assert.AreEqual(0, LMaterial.GetImageWidth);
  Assert.AreEqual(0, LMaterial.GetImageHeight);
  Assert.IsFalse(LMaterial.IsDefaulted);
end;

procedure TTestD3GuiMaterial.DovrebbeRestareSenzaImmagineNeFilmatoDopoGliAggiornamenti;
var
  LMaterial: IGuiMaterial;
begin
  LMaterial := TD3GuiMaterial.Create('m');
  LMaterial.UpdateCinematic(10);
  LMaterial.ResetCinematicTime(10);
  LMaterial.SetGuiSort;
  Assert.AreEqual(0, LMaterial.GetCinematicLength);
  Assert.AreEqual(0, LMaterial.GetImageWidth);
end;

end.
