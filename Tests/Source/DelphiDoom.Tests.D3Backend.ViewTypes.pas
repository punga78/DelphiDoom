{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the records of the view           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.ViewTypes;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendViewTypes = class(TObject)
  public
    [Test]
    procedure DovrebbeAvereLaDimensioneDiIdDrawVert;
    [Test]
    procedure DovrebbeAvereICampiDiIdDrawVertAlloStessoPosto;
    [Test]
    procedure DovrebbeFareIComandiDelTipoGiusto;
  end;

implementation

uses
  DelphiDoom.D3Backend.View.Types;

{ TTestD3BackendViewTypes }

procedure TTestD3BackendViewTypes.DovrebbeAvereLaDimensioneDiIdDrawVert;
begin
  // the stride of the client arrays: the hashes of glDrawElements read the elements at this distance
  Assert.AreEqual(D3_DRAW_VERT_SIZE, Integer(SizeOf(TD3DrawVert)));
  Assert.AreEqual(60, Integer(SizeOf(TD3DrawVert)));
end;

procedure TTestD3BackendViewTypes.DovrebbeAvereICampiDiIdDrawVertAlloStessoPosto;
var
  LVertex: TD3DrawVert;
  LBase: NativeInt;
begin
  LBase := NativeInt(@LVertex);
  Assert.AreEqual(NativeInt(0), NativeInt(@LVertex.Xyz) - LBase, 'xyz');
  Assert.AreEqual(NativeInt(12), NativeInt(@LVertex.St) - LBase, 'st');
  Assert.AreEqual(NativeInt(20), NativeInt(@LVertex.Normal) - LBase, 'normal');
  Assert.AreEqual(NativeInt(32), NativeInt(@LVertex.Tangents) - LBase, 'tangents');
  Assert.AreEqual(NativeInt(56), NativeInt(@LVertex.Color) - LBase, 'color');
end;

procedure TTestD3BackendViewTypes.DovrebbeFareIComandiDelTipoGiusto;
var
  LView: TD3BackendView;
  LCommand: TD3BackendCommand;
begin
  LView := Default(TD3BackendView);
  LView.IsMirror := True;
  LCommand := TD3BackendCommand.MakeDrawView(LView);
  Assert.IsTrue(LCommand.Kind = TD3BackendCommandKind.DrawView);
  Assert.IsTrue(LCommand.View.IsMirror);
  LCommand := TD3BackendCommand.MakeSetBuffer($0405, 7);
  Assert.IsTrue(LCommand.Kind = TD3BackendCommandKind.SetBuffer);
  Assert.AreEqual(Cardinal($0405), LCommand.Buffer);
  Assert.AreEqual(7, LCommand.FrameCount);
  Assert.IsFalse(LCommand.View.IsMirror);
end;

end.
