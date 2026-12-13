{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests - TD3ViewMouseLook                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.View.MouseLook;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Doom3.View.MouseLook, DelphiDoom.Tests.Doom3.View.FakePointer;

type
  /// <summary>The relative movement of the mouse</summary>
  [TestFixture]
  [Category('Doom3View')]
  TTestD3ViewMouseLook = class
  strict private
    FPointer: TD3ViewFakePointer;
    FLook: TD3ViewMouseLook;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDareIlMovimentoERimettereIlCursoreAlCentro;
    [Test]
    procedure DovrebbeTacereQuandoLaFinestraNonEDavanti;
  end;

implementation

procedure TTestD3ViewMouseLook.Setup;
begin
  FPointer := TD3ViewFakePointer.Create;
  FLook := TD3ViewMouseLook.Create(FPointer, FPointer);
end;

procedure TTestD3ViewMouseLook.TearDown;
begin
  FLook.Free;
end;

procedure TTestD3ViewMouseLook.DovrebbeDareIlMovimentoERimettereIlCursoreAlCentro;
var
  LX: Integer;
  LY: Integer;
begin
  FLook.Read(LX, LY);
  Assert.AreEqual(0, LX);
  Assert.AreEqual(150, FPointer.X);
  Assert.AreEqual(90, FPointer.Y);
  FPointer.Move(7, -3);
  FLook.Read(LX, LY);
  Assert.AreEqual(7, LX);
  Assert.AreEqual(-3, LY);
  Assert.AreEqual(150, FPointer.X);
end;

procedure TTestD3ViewMouseLook.DovrebbeTacereQuandoLaFinestraNonEDavanti;
var
  LX: Integer;
  LY: Integer;
begin
  FLook.Read(LX, LY);
  FPointer.Foreground := False;
  FPointer.Move(100, 100);
  FLook.Read(LX, LY);
  Assert.AreEqual(0, LX);
  Assert.AreEqual(250, FPointer.X, 'the cursor of another window must not be moved');
  FPointer.Foreground := True;
  FLook.Read(LX, LY);
  Assert.AreEqual(0, LY, 'coming back is not a movement');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3ViewMouseLook);

end.
