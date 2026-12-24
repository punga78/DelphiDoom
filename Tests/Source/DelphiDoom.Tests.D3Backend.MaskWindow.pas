{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - a window that reads the masks     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.MaskWindow;

{$I DelphiDoom.D3Backend.inc}

{$WARN SYMBOL_PLATFORM OFF}

interface

uses
  System.Math,
  DelphiDoom.D3Backend.Window.Intf;

type
  /// <summary>ID3BackendWindow that keeps the exception masks of the moment of the swap</summary>
  TTestD3BackendMaskWindow = class(TInterfacedObject, ID3BackendWindow)
  strict private
    FMask: TArithmeticExceptionMask;
    FSseBits: Byte;
  public
    /// <summary>Keeps the two masks</summary>
    procedure SwapBuffers;
    /// <summary>The mask of GetExceptionMask at the swap</summary>
    property Mask: TArithmeticExceptionMask read FMask;
    /// <summary>The mask bits of MXCSR at the swap, in the order of TArithmeticException</summary>
    property SseBits: Byte read FSseBits;
  end;

implementation

{ TTestD3BackendMaskWindow }

procedure TTestD3BackendMaskWindow.SwapBuffers;
var
  LSseMask: TSSEExceptionMask;
begin
  FMask := GetExceptionMask;
  LSseMask := GetSSEExceptionMask;
  FSseBits := Byte(LSseMask);
end;

end.
